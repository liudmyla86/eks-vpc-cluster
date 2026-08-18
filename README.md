# AWS VPC and EKS Cluster with Terraform

## Project Description

This project demonstrates how to provision AWS infrastructure for ML/MLOps workloads using Terraform.

The infrastructure is split into two independent Terraform configurations:

* vpc/ — creates the networking infrastructure.
* eks/ — creates the Amazon EKS cluster and managed node groups.

The EKS configuration receives VPC information through 'terraform_remote_state' stored in Amazon S3.

---

## Project Structure

eks-vpc-cluster/
├── eks/
│   ├── backend.tf
│   ├── data.tf
│   ├── main.tf
│   ├── outputs.tf
│   ├── terraform.tf
│   ├── variables.tf
│   └── .terraform.lock.hcl
│
├── vpc/
│   ├── backend.tf
│   ├── main.tf
│   ├── outputs.tf
│   ├── terraform.tf
│   ├── variables.tf
│   └── .terraform.lock.hcl
│
├── screenshots/
│   ├── eks-cluster-active.png
│   ├── eks-node-groups.png
│   └── kubectl-workload-labels.png
│
├── .gitignore
└── README.md

---

## Requirements

The following tools are required:

* Terraform
* AWS CLI
* kubectl
* AWS account with permissions to create VPC, EKS, EC2, IAM, S3 and related resources

Verify the installed tools:


terraform --version
aws --version
kubectl version --client

---

## AWS Region

The infrastructure is deployed in:

us-east-1

---

## VPC Configuration

The VPC is created using the official Terraform module:

terraform-aws-modules/vpc/aws

The VPC configuration includes:

* VPC CIDR: 10.0.0.0/16
* 2 Availability Zones
* 2 public subnets
* 2 private subnets
* Internet Gateway
* NAT Gateway
* DNS support
* DNS hostnames
* Kubernetes subnet tags

Worker nodes are deployed in private subnets.

A single NAT Gateway is used to reduce infrastructure cost in this educational environment.

### VPC Outputs

The VPC configuration exports:

vpc_id
public_subnets
private_subnets

These outputs are later consumed by the EKS Terraform configuration.

---

## Terraform Remote State

Terraform state is stored remotely in Amazon S3.

The VPC state is stored under:

vpc/terraform.tfstate

The EKS state is stored separately under:

eks/terraform.tfstate

The EKS configuration uses:

data "terraform_remote_state" "vpc"

to retrieve:

data.terraform_remote_state.vpc.outputs.vpc_id
data.terraform_remote_state.vpc.outputs.private_subnets

This keeps the VPC and EKS Terraform configurations independent.

---

## EKS Configuration

The EKS cluster is created using the official Terraform module:

terraform-aws-modules/eks/aws

Cluster configuration:

Cluster name: mlops-eks-cluster
Kubernetes version: 1.34

Both public and private Kubernetes API endpoint access are enabled.

The cluster uses the private subnets created by the VPC configuration.

---

## EKS Add-ons

The following EKS add-ons are installed:

* CoreDNS
* kube-proxy
* Amazon VPC CNI

The VPC CNI add-on is configured with:

before_compute = true

so that networking is available before the worker nodes are created.

---

## Managed Node Groups

The cluster contains two managed node groups:

### CPU Nodes

Name: cpu-nodes
Instance type: t3.small
Minimum size: 1
Desired size: 1
Maximum size: 2
Label: workload=cpu

### GPU / Workload Isolation Nodes

Name: gpu-nodes
Instance type: t3.small
Minimum size: 1
Desired size: 1
Maximum size: 2
Label: workload=gpu

For this educational environment, the gpu-nodes group does not use an actual GPU EC2 instance.

Instead, it demonstrates workload isolation while avoiding the higher cost of GPU instances.

The group also uses a Kubernetes taint to isolate GPU-type workloads.

---

## Deployment

Infrastructure must be created in the correct order.

### 1. Create the VPC

cd vpc
terraform init
terraform validate
terraform plan
terraform apply

Confirm the operation with:

yes

After deployment, Terraform returns:

vpc_id
public_subnets
private_subnets

---

## 2. Create the EKS Cluster

After the VPC has been successfully created:

cd ../eks
terraform init
terraform validate
terraform plan
terraform apply

Confirm with:

yes

Terraform creates:

* EKS control plane
* IAM roles and policies
* security groups
* EKS add-ons
* CPU managed node group
* GPU/workload managed node group

---

## Connect kubectl to EKS

After the EKS deployment completes:

aws eks update-kubeconfig \
  --region us-east-1 \
  --name mlops-eks-cluster

Verify access:

kubectl get nodes

Expected result:

NAME                          STATUS   ROLES    VERSION
ip-10-0-1-xx.ec2.internal    Ready    <none>   v1.34.x
ip-10-0-2-xx.ec2.internal    Ready    <none>   v1.34.x


Both worker nodes must have the status:

Ready

---

## Verify Workload Isolation

To display the workload labels:

kubectl get nodes -L workload

Expected result:

NAME                          STATUS   WORKLOAD
ip-10-0-1-xx.ec2.internal    Ready    cpu
ip-10-0-2-xx.ec2.internal    Ready    gpu

This confirms that the cluster contains separate worker node groups for different workload types.

---

## Screenshots

The following screenshots were collected to verify the deployment:


### Active EKS Cluster
![Active EKS Cluster](screenshots/eks-cluster-active.png)

### EKS Node Groups
![EKS Node Groups](screenshots/eks-node-groups.png)

### Kubernetes Nodes and Workload Isolation
![Kubernetes Nodes](screenshots/kubectl-workload-labels.png)

---

## Troubleshooting

During the initial deployment, the managed node groups returned:

NodeCreationFailure
Unhealthy nodes in the kubernetes cluster

The infrastructure was checked for:

* NAT Gateway connectivity
* private subnet routes
* worker node IAM policies
* EKS security groups

AWS Systems Manager diagnostic automation was also used:

AWSSupport-TroubleshootEKSWorkerNode

The EKS configuration was updated to explicitly install:

* vpc-cni
* kube-proxy
* coredns

After applying the updated configuration, both managed node groups were successfully created and both Kubernetes nodes reached the Ready state.

---

## Destroy Infrastructure

AWS resources should be deleted after verification to avoid unnecessary charges.

The order is important.

### 1. Destroy EKS first

cd eks
terraform destroy

Confirm:

yes

Wait until Terraform reports that the EKS resources have been destroyed.

### 2. Destroy VPC

Then:
cd ../vpc
terraform destroy


Confirm:

yes

EKS must be destroyed before the VPC because the cluster and worker nodes depend on VPC networking resources.

---

## Result

The project successfully demonstrates:

* Infrastructure as Code with Terraform
* AWS VPC provisioning
* public and private subnet configuration
* NAT Gateway configuration
* remote Terraform state in Amazon S3
* communication between independent Terraform configurations through terraform_remote_state
* Amazon EKS provisioning
* managed node groups
* workload isolation
* Kubernetes node labels and taints
* EKS add-ons
* cluster access using kubectl
* infrastructure cleanup using terraform destroy
