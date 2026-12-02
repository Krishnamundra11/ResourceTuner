# ResourceTuner Infrastructure & CI/CD Setup (Local VirtualBox + AWS Terraform + GitHub Actions)

This folder supports two workflows:
1. **Local Ubuntu VM (VirtualBox) Failover & Terraform Validation** — Test CI, Terraform validation, and HAProxy Primary/Backup failover 100% locally without touching live AWS EC2.
2. **AWS Production Deployment (Terraform + HAProxy + GitHub Actions)** — Provision 2 EC2 nodes + 1 HAProxy failover EC2 and deploy automatically when enabled.

---

## Part 1: Local Ubuntu VM (VirtualBox) Testing & Presentation Demo

Run these commands inside your Ubuntu VM after `git pull origin main`:

### 1. Install HAProxy (once)
```bash
sudo apt update && sudo apt install -y haproxy
```

### 2. Run the Local Primary/Backup Failover Demo
```bash
bash infra/local/run_failover_demo.sh
```
This launches:
- **Node 1 (Primary)** on `127.0.0.1:8001`
- **Node 2 (Backup)** on `127.0.0.1:8002`
- **HAProxy Load Balancer** on `http://localhost:8080/ui/`
- **HAProxy Live Stats Dashboard** on `http://localhost:8404/stats`

**Simulate Primary Failure (in a second terminal):**
```bash
kill $(cat /tmp/rt-node1.pid)
```
Watch `node1` turn **DOWN** in `http://localhost:8404/stats` within ~4 seconds while `http://localhost:8080/ui/` continues serving seamlessly via `node2`! Press `Ctrl+C` in the first terminal to stop all demo processes cleanly.

### 3. Validate Terraform Locally on the Ubuntu VM (Without Creating AWS Resources)
```bash
# Install Terraform if needed (Ubuntu/Debian), then validate:
cd infra
terraform init -backend=false
terraform validate
```
*(No AWS credentials or charges required for `validate`!)*

---

## Part 2: AWS Provisioning with Terraform (When Ready for Cloud Rollout)

1. Install **Terraform** (`>= 1.5.0`) and configure **AWS CLI** (`aws configure`).
2. Ensure an **EC2 Key Pair** exists in your target region (`ap-south-1` by default).
3. Configure variables:
   ```bash
   cd infra
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars and set key_name = "<your-ec2-keypair-name>"
   terraform init
   terraform plan
   terraform apply
   ```
4. Add `.env` API keys on both provisioned nodes and restart `resourcetuner`:
   ```bash
   ssh -i your-key.pem ubuntu@<node1_public_ip> "nano ~/ResourceTuner/.env && sudo systemctl restart resourcetuner"
   ssh -i your-key.pem ubuntu@<node2_public_ip> "nano ~/ResourceTuner/.env && sudo systemctl restart resourcetuner"
   ```

---

## Part 3: GitHub Actions CI/CD Behavior

- **On every `git push` to `main`:** Runs the **`ci`** job automatically (`pytest -v`, Vitest, Vite frontend build, and `terraform validate`) — **does NOT touch live EC2** unless deployment is explicitly enabled.
- **To enable automated CD rolling deploy:**
  1. Add Secrets in **Settings → Secrets and variables → Actions → Secrets**:
     - `EC2_SSH_KEY`, `NODE1_HOST`, `NODE2_HOST`, `PROXY_HOST`
  2. Add Repository Variable `ENABLE_DEPLOY` = `true` (under **Variables** tab), or trigger manually via **Actions → ResourceTuner CI/CD → Run workflow**.

## Teardown (AWS)
```bash
cd infra
terraform destroy
```
