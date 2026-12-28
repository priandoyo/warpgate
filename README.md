# Warpgate PAM Lab

A lightweight Privileged Access Management (PAM) workshop using Warpgate, Docker Compose, and Ubuntu SSH.

## 1. Architecture

```text
Administrator Browser
        |
        | HTTP/HTTPS :8888
        v
   Warpgate PAM
        |
        | SSH :22
        v
   Linux Target
   (Ubuntu 24.04)
```

## 2. Requirements

- Google Cloud Shell
- Docker Engine
- Docker Compose v2
- Web browser

Check installation:

```bash
docker --version
docker compose version
```

## 3. Deployment

Clone the repository:

```bash
git clone https://github.com/YOUR_USERNAME/warpgate-pam-lab.git
cd warpgate-pam-lab
```

Make scripts executable:

```bash
chmod +x deploy.sh check.sh
```

Deploy:

```bash
./deploy.sh
```

During initial setup, configure:

| Setting | Value |
|---|---|
| HTTP listener | 0.0.0.0:8888 |
| SSH listener | 0.0.0.0:2222 |
| Session recording | Enabled |
| Admin username | admin |
| Admin password | Choose your own |

Disable unused protocols for this introductory exercise.

## 4. Access Dashboard

In Google Cloud Shell:

1. Select Web Preview.
2. Select Preview on port 8888.
3. Open `/@warpgate/admin`.
4. Sign in with your admin credentials.

The lab uses a self-signed certificate, so your browser may display a security warning.

## 5. Configure Linux Target

In Warpgate, navigate to:

Manage → Targets → Add Target

Configure:

| Field | Value |
|---|---|
| Name | linux-lab |
| Protocol | SSH |
| Host | linux-server |
| Port | 22 |
| Username | demo |
| Authentication | Password |
| Password | WorkshopDemo123! |

The hostname `linux-server` is the Docker Compose service name.

## 6. Workshop Exercises

Open the `linux-lab` target and execute:

```bash
whoami
hostname
id
date
```

Test privileged access:

```bash
sudo whoami
sudo id
sudo ls -la /root
```

Expected result:

```text
root
```

Create a demonstration activity:

```bash
mkdir -p /tmp/bank-demo
echo "PAM workshop activity" > /tmp/bank-demo/activity.txt
cat /tmp/bank-demo/activity.txt
```

## 7. Audit Demonstration

Return to the Warpgate administration dashboard.

Explore:

- Sessions
- Recordings
- Logs
- Users
- Targets

Review the recorded SSH session and identify the commands executed.

## 8. Useful Commands

Check containers:

```bash
docker compose ps
```

View logs:

```bash
docker compose logs -f
```

Stop the environment:

```bash
docker compose down
```

Restart:

```bash
docker compose up -d
```

Rebuild Linux target:

```bash
docker compose up -d --build linux-server
```

Check services:

```bash
./check.sh
```

## 9. Cleanup

```bash
docker compose down
```

To reset all Warpgate configuration and recordings:

```bash
docker compose down
rm -rf ./data
```

## 10. Security Notice

This project is designed exclusively for isolated workshop demonstrations.

The Linux target uses a fixed demonstration password and passwordless sudo. Do not expose this environment as a production service or connect it to real banking infrastructure.

Delete the environment after the workshop.
