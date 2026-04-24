# 📘 Step-by-Step: Upload This Repo to GitHub
### Rameshbabu Lakshminarayana — Observability Platform

Follow these steps **in order** to create your GitHub repository and push all files.

---

## STEP 1 — Create a GitHub Account (skip if you have one)

1. Go to https://github.com
2. Click **Sign Up**
3. Use your email: `rameshbabu75.in@gmail.com`
4. Choose a username — suggestion: `rameshbabu-observability`

---

## STEP 2 — Create a New Repository on GitHub

1. Log in to GitHub
2. Click the **+** icon (top right) → **New repository**
3. Fill in:
   - **Repository name:** `rameshbabu-observability-aws`
   - **Description:** `AWS Observability Platform — Grafana + CloudWatch + IaC | Rameshbabu Lakshminarayana`
   - **Visibility:** `Public` (so recruiters/clients can see it) or `Private` (your choice)
   - ❌ Do NOT tick "Add a README file" — you already have one
   - ❌ Do NOT add .gitignore or license
4. Click **Create repository**
5. You'll see a page with a URL like: `https://github.com/YOUR_USERNAME/rameshbabu-observability-aws`
   → **Copy this URL — you'll need it in Step 4**

---

## STEP 3 — Install Git on Your Computer

### On Windows:
1. Go to https://git-scm.com/download/win
2. Download and run the installer (keep all defaults)
3. Open **Git Bash** (search in Start menu)

### On Mac:
```bash
# Open Terminal and run:
xcode-select --install
# Git is included with Xcode command line tools
```

### On Linux/Ubuntu:
```bash
sudo apt update && sudo apt install git -y
```

### Verify installation:
```bash
git --version
# Should print: git version 2.x.x
```

---

## STEP 4 — Configure Git with Your Identity

Open Terminal / Git Bash and run:

```bash
git config --global user.name "Rameshbabu Lakshminarayana"
git config --global user.email "rameshbabu75.in@gmail.com"
```

---

## STEP 5 — Copy the Repo Files to Your Computer

The files you downloaded from Claude are inside the folder `rameshbabu-observability-aws`.

Place that folder somewhere easy to find, for example:
- Windows: `C:\Users\YourName\projects\rameshbabu-observability-aws`
- Mac/Linux: `~/projects/rameshbabu-observability-aws`

---

## STEP 6 — Initialise Git and Push to GitHub

Open Terminal / Git Bash, then run these commands **one by one**:

```bash
# 1. Go to your project folder
#    (replace the path with wherever you saved the folder)
cd ~/projects/rameshbabu-observability-aws

# 2. Initialise a git repository
git init

# 3. Add all files
git add .

# 4. Make your first commit
git commit -m "Initial commit — AWS Observability Platform by Rameshbabu Lakshminarayana"

# 5. Rename the default branch to 'main'
git branch -M main

# 6. Link to your GitHub repo
#    (replace YOUR_USERNAME with your actual GitHub username)
git remote add origin https://github.com/YOUR_USERNAME/rameshbabu-observability-aws.git

# 7. Push all files to GitHub
git push -u origin main
```

When prompted, enter your **GitHub username** and **password** (or Personal Access Token — see note below).

> **Note on password:** GitHub no longer accepts plain passwords for git push.
> You need a **Personal Access Token (PAT)**:
> 1. GitHub → Settings → Developer Settings → Personal Access Tokens → Tokens (classic)
> 2. Click "Generate new token (classic)"
> 3. Give it a name, set expiry, tick **repo** scope
> 4. Copy the token — use it as your password when git asks

---

## STEP 7 — Add GitHub Actions Secrets

Your CI/CD pipelines need AWS credentials. Add them as secrets:

1. Go to your repo on GitHub
2. Click **Settings** → **Secrets and variables** → **Actions**
3. Click **New repository secret** for each of these:

| Secret Name | Value | Where to find it |
|-------------|-------|-----------------|
| `AWS_ACCESS_KEY_ID` | Your IAM access key | AWS Console → IAM → Users → Your user → Security credentials |
| `AWS_SECRET_ACCESS_KEY` | Your IAM secret key | Same place (only shown once at creation) |
| `AWS_REGION` | `ap-south-1` | Your preferred AWS region |
| `ALERT_EMAIL` | `rameshbabu75.in@gmail.com` | Your email for SNS alerts |
| `SSO_ORG_ID` | Your IAM Identity Center org ID | AWS Console → IAM Identity Center → Settings |
| `LAMBDA_BUCKET` | Your S3 bucket name | Create a bucket in S3 first |

---

## STEP 8 — Verify Everything is on GitHub

1. Go to `https://github.com/YOUR_USERNAME/rameshbabu-observability-aws`
2. You should see all folders and files:
   - `.github/workflows/` — 2 workflow files
   - `cloudformation/` — grafana, cloudwatch, sns, custom-resources
   - `grafana/` — dashboards, alerts, notification-templates
   - `scripts/` — shell scripts
   - `docs/` — PROJECT_NARRATIVE.md
   - `README.md`
3. Click **Actions** tab → you'll see the workflows listed (they run on push to `main`)

---

## STEP 9 — How to Make Changes in Future

Whenever you want to update anything:

```bash
# 1. Go to your project folder
cd ~/projects/rameshbabu-observability-aws

# 2. Edit the file you want to change
#    (use any text editor — VS Code recommended)

# 3. Stage your changes
git add .

# 4. Commit with a description of what you changed
git commit -m "Updated alert thresholds for production environment"

# 5. Push to GitHub (this triggers auto-deploy via GitHub Actions!)
git push
```

That's it — GitHub Actions will automatically deploy your changes to AWS Grafana.

---

## STEP 10 — (Optional) Install VS Code for Easy Editing

VS Code makes editing YAML, JSON, and shell scripts much easier:

1. Download from https://code.visualstudio.com
2. Open your project: `File → Open Folder → rameshbabu-observability-aws`
3. Recommended extensions:
   - **YAML** (by Red Hat) — syntax highlighting for CloudFormation
   - **GitLens** — see git history inline
   - **GitHub Actions** — visualise workflows

---

## Quick Reference — Common Git Commands

```bash
git status                    # See what files have changed
git add filename.yaml         # Stage a specific file
git add .                     # Stage all changes
git commit -m "message"       # Save a snapshot
git push                      # Upload to GitHub
git pull                      # Download latest from GitHub
git log --oneline             # See commit history
git diff                      # See what changed
```

---

*Rameshbabu Lakshminarayana | rameshbabu75.in@gmail.com | Bengaluru*
