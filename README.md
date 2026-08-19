AWS VPC, EKS and Argo CD with Terraform

Project Description

This repository provisions AWS infrastructure for Kubernetes/MLOps workloads using Terraform and installs Argo CD into an existing Amazon EKS cluster through the Terraform Helm provider.

The infrastructure is split into three independent Terraform configurations:

vpc/ — creates the AWS networking layer.

eks/ — creates the Amazon EKS cluster and managed node groups.

terraform/argocd/ — installs Argo CD into the EKS cluster.

A separate GitOps repository is used for Kubernetes manifests:

https://github.com/liudmyla86/goit-argo

Argo CD watches that repository through an ApplicationSet.

Project Structure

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
├── terraform/
│   └── argocd/
│       ├── backend.tf
│       ├── main.tf
│       ├── outputs.tf
│       ├── provider.tf
│       ├── terraform.tf
│       ├── variables.tf
│       └── values/
│           └── argocd-values.yaml
│
├── screenshots/
│   ├── eks-cluster-active.png
│   ├── eks-node-groups.png
│   ├── kubectl-workload-labels.png
│   ├── argocd-pods.png
│   ├── argocd-applications.png
│   ├── argocd-ui.png
│   └── nginx-demo.png
│
├── .gitignore
└── README.md

Requirements

Required tools:

Terraform

AWS CLI

kubectl

Git

AWS account with permissions for VPC, EKS, EC2, IAM, S3 and related services

Verify the tools:

terraform --version
aws --version
kubectl version --client
git --version

AWS Region

us-east-1

VPC Configuration

The VPC is created using the official Terraform module:

terraform-aws-modules/vpc/aws

The VPC contains:

CIDR: 10.0.0.0/16

2 Availability Zones

2 public subnets

2 private subnets

Internet Gateway

NAT Gateway

DNS support

DNS hostnames

Kubernetes subnet tags

Worker nodes are deployed in private subnets.

A single NAT Gateway is used to reduce cost in this educational environment.

VPC Outputs

The VPC configuration exports:

vpc_id
public_subnets
private_subnets

Terraform Remote State

Terraform state is stored remotely in Amazon S3.

VPC state:

vpc/terraform.tfstate

EKS state:

eks/terraform.tfstate

The EKS configuration reads VPC outputs using:

data "terraform_remote_state" "vpc"

The Argo CD Terraform configuration reads EKS information from the EKS remote state.

EKS Configuration

The EKS cluster is created using:

terraform-aws-modules/eks/aws

Cluster configuration:

Cluster name: mlops-eks-cluster
Kubernetes version: 1.34
Region: us-east-1

Both public and private Kubernetes API endpoint access are enabled.

EKS Add-ons

The following add-ons are installed:

CoreDNS

kube-proxy

Amazon VPC CNI

The VPC CNI is configured with:

before_compute = true

Managed Node Groups

CPU Nodes

Name: cpu-nodes
Instance type: t3.small
Minimum size: 1
Desired size: 2
Maximum size: 2
Label: workload=cpu

The CPU node group was scaled to two nodes so that Argo CD workloads and the demo application could run simultaneously.

GPU / Workload Isolation Nodes

Name: gpu-nodes
Instance type: t3.small
Minimum size: 1
Desired size: 1
Maximum size: 2
Label: workload=gpu

For this educational environment, this group uses t3.small instead of a real GPU instance.

A Kubernetes taint is used to demonstrate workload isolation.

1. Deploy VPC

cd vpc
terraform init
terraform validate
terraform plan
terraform apply

Confirm with:

yes

2. Deploy EKS

cd ../eks
terraform init
terraform validate
terraform plan
terraform apply

Confirm with:

yes

Connect kubectl to EKS

aws eks update-kubeconfig --region us-east-1 --name mlops-eks-cluster

Verify:

kubectl get nodes

Expected result: all worker nodes should be Ready.

Example:

NAME                         STATUS   ROLES    VERSION
ip-10-0-1-110.ec2.internal  Ready    <none>   v1.34.x
ip-10-0-1-145.ec2.internal  Ready    <none>   v1.34.x
ip-10-0-2-207.ec2.internal  Ready    <none>   v1.34.x

Check workload labels:

kubectl get nodes -L workload

3. Deploy Argo CD with Terraform

Argo CD is deployed as a Terraform helm_release into namespace:

infra-tools

Terraform directory:

terraform/argocd

The Helm values are stored in:

terraform/argocd/values/argocd-values.yaml

The values file contains configuration for:

ClusterIP

extraArgs

RBAC

reconciliation timeouts

Deploy Argo CD:

cd terraform/argocd
terraform init
terraform validate
terraform plan
terraform apply

Confirm with:

yes

Verify Argo CD

Check pods:

kubectl get pods -n infra-tools

Expected Argo CD components include:

argocd-application-controller
argocd-applicationset-controller
argocd-dex-server
argocd-notifications-controller
argocd-redis
argocd-repo-server
argocd-server

All should eventually be Running.

Open Argo CD UI

Run:

kubectl -n infra-tools port-forward svc/argocd-server 8080:80

Open:

http://localhost:8080

Username:

admin

PowerShell command to retrieve the initial password:

$pwd = kubectl -n infra-tools get secret argocd-initial-admin-secret -o jsonpath="{.data.password}"; [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($pwd))

GitOps Repository

Kubernetes manifests are stored in a separate repository:

https://github.com/liudmyla86/goit-argo

Argo CD uses an ApplicationSet that watches:

namespace/*

Verify generated Applications:

kubectl get applications -n infra-tools

Expected result:

NAME          SYNC STATUS   HEALTH STATUS
application   Synced        Healthy
infra-tools   Synced        Healthy

Verify Demo Application

Deployment:

kubectl get deploy -n application

Expected:

NAME         READY   UP-TO-DATE   AVAILABLE
demo-nginx   2/2     2            2

Pods:

kubectl get pods -n application

Expected: two demo-nginx pods with status Running.

Access Demo Application

kubectl -n application port-forward deployment/demo-nginx 8081:80

Open:

http://localhost:8081

Expected page:

Welcome to nginx!

Troubleshooting

During the first GitOps deployment, the demo Nginx pods remained in Pending.

The scheduler events were checked with:

kubectl get events -n application --sort-by=.lastTimestamp

The scheduler reported:

0/2 nodes are available:
1 Too many pods,
1 node(s) had untolerated taint(s)

The workload-isolation node could not accept the Nginx pods because of its NoSchedule taint.

The CPU node group was therefore scaled from one to two worker nodes. After the additional CPU node became Ready, Kubernetes automatically scheduled the Nginx pods and the Argo CD application reached:

Synced / Healthy

Screenshots

Active EKS Cluster

![alt text](eks-cluster-active.png.png)

EKS Node Groups


![alt text](eks-node-groups.png.png)
Kubernetes Workload Labels

![alt text](kubectl-workload-labels.png.png)

Argo CD Pods
![alt text](<Argo CD Pods.png>)


Argo CD Applications

![alt text](<Argo CD Applications.png>)

Argo CD UI

![alt text](<Argo CD UI.png>)

Nginx Demo

![alt text](<Nginx Demo.png>)

Destroy Infrastructure

To avoid unnecessary AWS charges, destroy resources after verification.

1. Destroy Argo CD

cd terraform/argocd
terraform destroy

2. Destroy EKS

cd ../../eks
terraform destroy

3. Destroy VPC

cd ../vpc
terraform destroy

The S3 backend can be preserved if Terraform state files need to be retained.

Result

This repository demonstrates:

Infrastructure as Code with Terraform

AWS VPC provisioning

Amazon EKS provisioning

managed node groups

Kubernetes labels and taints

workload isolation

remote Terraform state in S3

Helm deployment through Terraform

Argo CD installation

Argo CD UI access

ApplicationSet-based GitOps integration

automated Kubernetes synchronization

application health verification

infrastructure cleanup