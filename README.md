# VProfile EKS Infrastructure

Terraform configuration for an Amazon EKS cluster in `us-east-1`.

## What it creates

- A VPC with two public subnets across two Availability Zones, an internet gateway, and public routing.
- An EKS cluster with a public API endpoint and a managed node group in the public subnets.
- IAM roles and policies for the cluster and worker nodes.
- The AWS EBS CSI Driver add-on, using IRSA and the cluster's OIDC provider. The EKS add-on manages its Kubernetes service account.

There are no private subnets or NAT gateways. Worker nodes are placed in public subnets and receive public IP addresses.

## Prerequisites

- Terraform `>= 1.5.0`
- AWS CLI credentials authorized to create EKS, EC2/VPC, IAM, and S3 resources
- An S3 bucket that already exists for Terraform state

The S3 backend is configured for `us-east-1` in `backend.tf`. The bucket is not created by this configuration; S3 backends must exist before Terraform initialization. No DynamoDB lock table is configured.

## Initialize and deploy

Replace `YOUR_EXISTING_BUCKET` with an existing S3 bucket name:

```sh
terraform init \
  -backend-config="bucket=YOUR_EXISTING_BUCKET" \
  -backend-config="key=vprofile/terraform.tfstate"

terraform plan
terraform apply
```

## Pull request validation

Pull requests run Terraform formatting checks and validation. Pull requests from branches in this repository also run a plan against the S3 state backend; the workflow does not apply changes. Plans are skipped for fork PRs to avoid granting AWS state access to untrusted code. Configure these GitHub repository settings:

- Repository variable `TF_STATE_BUCKET`: the existing Terraform state bucket.
- Repository secret `AWS_ROLE_TO_ASSUME`: the ARN of an AWS role that GitHub Actions can assume using OIDC.

Configure the role's OIDC trust policy to allow this repository's `pull_request` subject. Grant it read access to the state object and only the AWS read permissions required by Terraform planning. The state key is `vprofile/terraform.tfstate`.

Configure `kubectl` after deployment:

```sh
aws eks update-kubeconfig \
  --region us-east-1 \
  --name "$(terraform output -raw cluster_name)"

kubectl get nodes
```

## Variables

| Variable | Default | Description |
| --- | --- | --- |
| `aws_region` | `us-east-1` | AWS region |
| `cluster_name` | `vprofile-eks-cluster` | EKS cluster name |
| `vpc_cidr` | `10.0.0.0/16` | VPC CIDR block |
| `node_instance_type` | `t3.small` | Worker node instance type |
| `node_min_size` | `3` | Minimum node count |
| `node_max_size` | `4` | Maximum node count |
| `node_desired_size` | `3` | Desired node count |

Override values with `-var`, a `.tfvars` file, or environment variables. Review the resulting plan before applying.

## Outputs

- `cluster_endpoint` — EKS API server endpoint
- `cluster_name` — EKS cluster name
- `cluster_arn` — EKS cluster ARN

## Cleanup

To delete the resources managed by this configuration, run:

```sh
terraform destroy
```
