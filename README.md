# Jenkins CI/CD: Dockerized Nginx Web App on AWS

Checkout → Build Docker image → Push to Docker Hub → Deploy on port 8080 → Verify with curl.
Triggered automatically by **Poll SCM**.

| File | Purpose |
|------|---------|
| `index.html` | Page showing Name, Roll Number, Section |
| `Dockerfile` | Nginx (alpine) image serving `index.html` |
| `Jenkinsfile` | Declarative pipeline |
| `aws-ec2-setup.sh` | Installs Docker + Jenkins on EC2 |

---

## Step 0 – Edit your details
- `index.html`: replace `YOUR_NAME`, `YOUR_ROLL_NUMBER`, `YOUR_SECTION`.
- `Jenkinsfile`: set `DOCKERHUB_USER` and `GIT_REPO_URL`.

## Step 1 – Launch EC2 (AWS Console)
1. EC2 → **Launch instance**: Ubuntu 24.04, `t2.medium` (t2.micro is too small for Jenkins), 15+ GB disk, a key pair.
2. **Security group inbound rules**:
   | Port | Use |
   |------|-----|
   | 22   | SSH |
   | 9090 | Jenkins UI |
   | 8080 | Web app |
3. Under *Advanced details → User data*, paste `aws-ec2-setup.sh` (or SSH in and run `sudo ./aws-ec2-setup.sh`).

> Jenkins normally uses 8080. The script moves it to **9090** so the app can use **8080**.

## Step 2 – Push code to GitHub
Create an empty repo `jenkins-setup` on GitHub, then from this folder:
```bash
git init
git add index.html Dockerfile Jenkinsfile README.md aws-ec2-setup.sh
git commit -m "Add Nginx app, Dockerfile and Jenkinsfile"
git branch -M main
git remote add origin https://github.com/vivek1234-byte/jenkins-setup.git
git push -u origin main
```
(GitHub asks for a Personal Access Token as the password.)

## Step 3 – Set up Jenkins
1. Open `http://<EC2-PUBLIC-IP>:9090`.
2. Get the unlock password: `sudo cat /var/lib/jenkins/secrets/initialAdminPassword`.
3. Install suggested plugins (includes Git + Pipeline). Create admin user.
4. **Docker Hub credentials**: Manage Jenkins → Credentials → System → Global → **Add Credentials**
   - Kind: *Username with password*
   - Username: Docker Hub username
   - Password: Docker Hub **access token** (Docker Hub → Account Settings → Personal access tokens)
   - ID: `dockerhub-creds`

## Step 4 – Create the pipeline job
1. **New Item** → name `nginx-student-app` → **Pipeline** → OK.
2. **Build Triggers** → tick **Poll SCM**, schedule: `H/2 * * * *`
   (the `triggers { pollSCM(...) }` block in the Jenkinsfile also sets this after the first run).
3. **Pipeline** → Definition: *Pipeline script from SCM*
   - SCM: Git, Repository URL: your GitHub repo URL
   - Branch: `*/main`, Script Path: `Jenkinsfile`
4. Save → **Build Now** (first run must be manual so Jenkins registers the trigger).

## Step 5 – Verify
- Console output shows all 5 stages green and `Website is UP on port 8080`.
- Browser: `http://<EC2-PUBLIC-IP>:8080`
- Docker Hub shows `<user>/nginx-student-app` with tags `latest` and the build number.

## Step 6 – Test Poll SCM
Edit `index.html` (e.g. change the section), commit and push. Within ~2 minutes Jenkins starts a
new build by itself ("Started by an SCM change"); refresh port 8080 to see the change.

## Troubleshooting
| Problem | Fix |
|--------|-----|
| `permission denied ... docker.sock` | `sudo usermod -aG docker jenkins && sudo systemctl restart jenkins` |
| Port 8080 already in use | Jenkins still on 8080 – check the override in `/etc/systemd/system/jenkins.service.d/` |
| Can't open site in browser | Security group missing port 8080 |
| Docker login fails | Use an access token; check credential ID is `dockerhub-creds` |
