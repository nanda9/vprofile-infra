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
- AWS CLI
- An AWS IAM role authorized to manage the required EKS, EC2/VPC, IAM, and S3 resources
- An existing S3 bucket for Terraform state
- A GitHub repository configured for OIDC authentication with AWS

The S3 backend is configured for `us-east-1` in `backend.tf`. The bucket is not created by this configuration; it must exist before Terraform initialization.

The backend uses S3 state locking only if configured separately. No DynamoDB lock table is configured.

## Deployment workflow

Infrastructure deployment is managed through GitHub Actions.

### 1. Pull Request

Create a feature branch and open a pull request targeting `main`.

The **Terraform PR plan** workflow performs these steps:

- Checks Terraform formatting using `terraform fmt -check -recursive`.
- Initializes Terraform without the backend.
- Validates the Terraform configuration.
- For pull requests originating from this repository, assumes the AWS role using GitHub OIDC.
- Initializes the S3 backend.
- Runs `terraform plan` against the shared state.

The PR workflow does not apply infrastructure changes.

AWS planning is skipped for fork pull requests to avoid granting AWS state access to untrusted code.

### 2. Merge to main

After the pull request is reviewed and merged into `main`, the **Terraform Apply** workflow starts automatically.

It performs these steps:

1. Checks out the `main` branch.
2. Configures AWS credentials using GitHub OIDC.
3. Initializes the Terraform S3 backend.
4. Creates a fresh Terraform plan.
5. Requests manual approval through a GitHub issue.
6. Applies the saved Terraform plan after approval.

### 3. Manual approval

The approval workflow uses `trstringer/manual-approval@v1`.

The configured approver is `nanda9`, and one approval is required.

After the workflow creates the approval issue:

- Review the Terraform plan using the link in the issue.
- Comment `approve` to authorize deployment.
- Comment `deny` to reject deployment.

The approval step has a six-hour timeout.

Terraform apply runs only after the approval action succeeds.

### 4. GitHub repository configuration

Configure the following GitHub repository settings.

**Repository secret**

| Name | Value |
|---|---|
| `AWS_ROLE_TO_ASSUME` | ARN of `GitHubActionsTerraformRole` |

**Repository variable**

| Name | Value |
|---|---|
| `TF_STATE_BUCKET` | `gitops-terraform-state231` |

**AWS OIDC configuration**

The AWS IAM role must trust the GitHub OIDC provider:

- Provider: `token.actions.githubusercontent.com`
- Audience: `sts.amazonaws.com`
- Repository: `nanda9/vprofile-infra`
- Allowed subjects: the repository's pull-request and `main` branch subjects.

The GitHub Actions role requires:

- S3 state read access for Terraform planning.
- S3 state read/write access for Terraform apply.
- Required EC2/VPC permissions.
- Required EKS permissions.
- Required IAM permissions.
- Permission to pass the necessary IAM roles.

Grant only the permissions needed by the Terraform configuration.

### 5. Terraform backend configuration

The shared Terraform state is stored in Amazon S3.

| Setting | Value |
|---|---|
| Backend | S3 |
| Region | `us-east-1` |
| Bucket | `gitops-terraform-state231` |
| State key | `vprofile/terraform.tfstate` |

The bucket must exist before Terraform initialization.

Both local Terraform and GitHub Actions must use the same backend bucket and key to work with the same state.

### 6. Local Terraform validation

Use these commands for local formatting, initialization, validation, and plan review:

```sh
terraform fmt -check -recursive

terraform init \
  -backend-config="bucket=gitops-terraform-state231" \
  -backend-config="key=vprofile/terraform.tfstate"

terraform validate

terraform plan
```

Do not run local `terraform apply` for the GitHub Actions deployment workflow.

The intended deployment process is:

`Feature Branch → Pull Request → Terraform Plan → Merge to main → Manual Approval → Terraform Apply`

## Configure kubectl after deployment

After the EKS cluster has been created, configure your local Kubernetes access:

```sh
aws eks update-kubeconfig \
  --region us-east-1 \
  --name "$(terraform output -raw cluster_name)"
```

Verify cluster connectivity:

```sh
kubectl get nodes
kubectl get pods -A
kubectl get svc -A
```

## Variables

| Variable | Default | Description |
|---|---|---|
| `aws_region` | `us-east-1` | AWS region |
| `cluster_name` | `vprofile-eks-cluster` | EKS cluster name |
| `vpc_cidr` | `10.0.0.0/16` | VPC CIDR block |
| `node_instance_type` | `t3.small` | Worker node instance type |
| `node_min_size` | `3` | Minimum node count |
| `node_max_size` | `4` | Maximum node count |
| `node_desired_size` | `3` | Desired node count |

Override values with `-var`, a `.tfvars` file, or environment variables. Always review the resulting Terraform plan before deployment.

## Outputs

| Output | Description |
|---|---|
| `cluster_endpoint` | EKS API server endpoint |
| `cluster_name` | EKS cluster name |
| `cluster_arn` | EKS cluster ARN |

## Cleanup

To delete resources managed by this Terraform configuration, use the Terraform destroy workflow only after reviewing its impact.

```sh
terraform plan -destroy
terraform destroy
```

**Warning:** Destroying the infrastructure will remove the managed EKS cluster and associated resources. Review the plan carefully before proceeding.