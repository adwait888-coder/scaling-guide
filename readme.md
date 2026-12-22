# Highly Available Nginx on AWS (Terraform)

An Nginx site running in two Availability Zones behind an Application Load Balancer, with an Auto Scaling group that replaces failed instances. All infrastructure is defined in Terraform.

## Architecture

```mermaid
flowchart LR
    U[Internet] -->|HTTP :80| ALB[Application Load Balancer]
    ALB --> A[EC2 + Nginx container<br/>ap-south-1a]
    ALB --> B[EC2 + Nginx container<br/>ap-south-1b]
    ASG[Auto Scaling group<br/>min 2, max 4] -.manages.-> A
    ASG -.manages.-> B
```

- **Network:** VPC `10.0.0.0/16`, two public subnets, Internet Gateway, route table
- **Compute:** `t3.micro`, latest Amazon Linux 2023 AMI, launch template with IMDSv2 required
- **Web server:** `nginx:1.27` in Docker, set up by user data at boot
- **Health checks:** ELB health checks on `/` every 15 seconds
- **Security:** instances accept HTTP only from the load balancer; no SSH port is open

## Project structure

| File | Purpose |
|---|---|
| `versions.tf` | Terraform and AWS provider versions, region |
| `network.tf` | VPC, subnets, routing |
| `security.tf` | Security groups and rules |
| `alb.tf` | Load balancer, target group, listener |
| `asg.tf` | AMI lookup, launch template, Auto Scaling group |
| `outputs.tf` | Load balancer URL |
| `files/user_data.sh` | Instance bootstrap script |
| `files/index.html` | Web page showing the serving zone and instance ID |

## Prerequisites

- Terraform 1.10.5 (exact version)
- AWS CLI v2 configured with credentials
- IAM permissions for EC2, VPC, load balancing and Auto Scaling

## Usage

```bash
git clone https://github.com/adwait888-coder/scaling-guide.git
cd scaling-guide
terraform init
terraform plan
terraform apply
```

Open the `alb_dns_name` output in a browser. Instances may take a few minutes to become healthy.

> `user_data.sh` downloads `index.html` from a pinned commit of this repository. After editing the page, push it and update the commit hash in the script.

## Failover test

1. Terminate one `nginx-web` instance from the EC2 console.
2. The Auto Scaling group launches a replacement.
3. Refresh the page to see which zone and instance answered.

A `504 Gateway Time-out` was observed once during testing; the site served pages again afterwards.

### Before termination

**Page served from ap-south-1b (i-0a0cbe82d6c001abe)**

![Page served from ap-south-1b (i-0a0cbe82d6c001abe)](screenshots/one.png)

**Page served from ap-south-1a (i-060f72fa6758a2d38)**

![Page served from ap-south-1a (i-060f72fa6758a2d38)](screenshots/two.png)

**Two running instances**

![Two running instances](screenshots/four.png)

### During the test

**Old instance terminated, replacement running**

![Old instance terminated, replacement running](screenshots/five.png)

**504 Gateway Time-out**

![504 Gateway Time-out](screenshots/six.png)

### After replacement

**Page served by the replacement in ap-south-1a (i-0519dc8b72df5fee7)**

![Page served by the replacement in ap-south-1a (i-0519dc8b72df5fee7)](screenshots/three.png)

**ap-south-1b highlighted**

![ap-south-1b highlighted](screenshots/seven.png)

**Status bar showing the replacement instance**

![Status bar showing the replacement instance](screenshots/eight.png)

## Cleanup

AWS resources cost money while running. Destroy them after practice:

```bash
terraform destroy
```

## Limitations

- HTTP only, no TLS
- No scaling policy, so the group does not grow with load
- Instances are in public subnets
- Local Terraform state
- Single region

## Author

Adwait Thatte
