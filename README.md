# Warpgate PAM Workshop — Google Cloud Shell

A hands-on workshop to deploy and explore **Warpgate**, an open-source Privileged Access Management (PAM) and SSH gateway solution, using Docker Compose in Google Cloud Shell.

This workshop demonstrates how privileged access can be controlled, monitored, and audited through a centralized gateway.

## 1. Workshop Objectives

By completing this workshop, participants will understand:

1. What Privileged Access Management (PAM) is.
2. How a bastion host or privileged access gateway works.
3. How to deploy Warpgate using Docker.
4. How to configure an SSH target.
5. How to manage privileged user access.
6. How session recording and audit trails work.
7. How to troubleshoot common infrastructure and authentication problems.

## 2. Architecture

The workshop uses three Docker containers:

```text
                Administrator
                      |
                      |
                Web Browser
                      |
                      v
             Google Cloud Shell
                      |
                 Web Preview
                  Port 8080
                      |
                      v
              Nginx Reverse Proxy
                 HTTP :8080
                      |
                      v
                Warpgate PAM
                 HTTPS :8888
                 SSH   :2222
                      |
                      |
                Docker Network
                      |
                      v
                 Linux Server
                   SSH :22
```

### Components

| Component | Purpose |
|---|---|
| Warpgate | PAM gateway and access management |
| Nginx | Reverse proxy for browser access |
| Linux Server | Target server for SSH access |
| Docker Compose | Container orchestration |
| Google Cloud Shell | Workshop environment |

### Port Configuration

| Service | Host Port | Container Port |
|---|---:|---:|
| Nginx Web Interface | 8080 | 8080 |
| Warpgate Web Interface | 8888 | 8888 |
| Warpgate SSH Gateway | 2223 | 2222 |
| Linux SSH | Internal only | 22 |

Note: Google Cloud Shell already uses port 2222 for its own SSH service. Therefore, Warpgate uses host port 2223 while retaining its internal port 2222.

## 3. Technology Stack

- Ubuntu 24.04
- Docker
- Docker Compose
- Warpgate v0.32.0
- Nginx Alpine
- OpenSSH Server

## 4. Repository Structure

```text
warpgate/
│
├── README.md
├── compose.yaml
├── deploy.sh
├── check.sh
├── .gitignore
│
├── nginx/
│   └── default.conf
│
├── target/
│   ├── Dockerfile
│   └── sshd_config
│
└── data/
    ├── warpgate.yaml
    ├── db
    ├── TLS certificates
    └── SSH keys
```

The `data/` directory is generated at runtime and should not be committed to GitHub.

## 5. Deployment Procedure

### Step 1 — Check Docker

```bash
docker --version
docker compose version
```

### Step 2 — Clone the Repository

```bash
git clone https://github.com/priandoyo/warpgate.git

cd warpgate
```

### Step 3 — Set Script Permissions

```bash
chmod +x deploy.sh check.sh
```

### Step 4 — Build the Linux Target

```bash
docker compose build linux-server
```

This builds an Ubuntu-based SSH server with:

- OpenSSH Server
- User `demo`
- Sudo privileges
- Password authentication

Workshop credentials:

```text
Username: demo
Password: WorkshopDemo123!
```

**Security warning:** These credentials and passwordless sudo are only for an isolated workshop. Never use them in production.

### Step 5 — Initialize Warpgate

First, ensure that the `data` directory is writable:

```bash
mkdir -p data

sudo chown -R $(id -u):$(id -g) data

chmod 755 data
```

Run the setup wizard:

```bash
docker compose run --rm warpgate setup
```

Recommended setup:

| Configuration | Selection |
|---|---|
| Record user sessions | Yes |
| Admin password | Choose your own |

Warpgate generates:

- `warpgate.yaml`
- SQLite database
- Root CA certificate
- TLS certificate
- SSH host keys
- SSH client keys

### Step 6 — Start Warpgate

```bash
docker compose up -d
```

Check container status:

```bash
docker compose ps
```

### Step 7 — Configure Nginx

Warpgate uses HTTPS on port 8888. Google Cloud Shell Web Preview did not successfully forward requests directly to this listener in our initial setup.

We introduced Nginx as a reverse proxy.

File: `nginx/default.conf`

```nginx
server {
    listen 8080;
    server_name _;

    location / {
        proxy_pass https://warpgate:8888;

        proxy_ssl_verify off;

        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto https;

        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
    }
}
```

The disabled upstream certificate verification is a lab convenience, not a production security recommendation.

### Step 8 — Add Nginx to Docker Compose

Add the following service to `compose.yaml`:

```yaml
nginx:
  image: nginx:alpine
  container_name: warpgate-proxy
  ports:
    - "8080:8080"
  volumes:
    - ./nginx/default.conf:/etc/nginx/conf.d/default.conf:ro
  depends_on:
    - warpgate
  restart: unless-stopped
```

Start the environment:

```bash
docker compose up -d
```

Check:

```bash
docker compose ps
```

Expected containers:

- warpgate
- linux-server
- warpgate-proxy

### Step 9 — Access the Dashboard

In Google Cloud Shell:

1. Open Web Preview.
2. Select Preview on port 8080.
3. Navigate to `/@warpgate/admin`.

Login credentials:

```text
Username: admin
Password: The password configured during setup
```

## 6. Troubleshooting and Lessons Learned

This was the most valuable part of the workshop.

### Problem 1 — Permission Denied

Initial error:

```text
ERROR Fatal error error=Permission denied (os error 13)
```

Investigation:

```bash
ls -ld data
```

Result:

```text
drwxr-xr-x root root data
```

The directory was owned by root.

Solution:

```bash
sudo chown -R $(id -u):$(id -g) data
chmod 755 data
```

**Lesson learned:** Containerized applications still depend on host filesystem permissions when using bind mounts.

### Problem 2 — Interrupted Setup

Error:

```text
ERROR Fatal error error=IO error: read interrupted
```

Cause:

The interactive setup was interrupted with Ctrl+C.

Solution:

Run the setup again and allow the wizard to finish.

**Lesson learned:** Interactive container processes require an active terminal and uninterrupted input.

### Problem 3 — Port 2222 Already in Use

Error:

```text
failed to bind host port 0.0.0.0:2222/tcp:
address already in use
```

Investigation:

```bash
sudo ss -ltnp | grep ':2222'
```

Result:

```text
users:(("sshd",pid=86,fd=3))
```

Google Cloud Shell already uses port 2222.

Solution:

Change the Docker port mapping:

```yaml
ports:
  - "8888:8888"
  - "2223:2222"
```

**Lesson learned:** Host ports and container ports are different. We can change the external port without changing the application's internal listener.

### Problem 4 — Cloud Shell Web Preview Cannot Connect

Initial error:

```text
Unable to forward your request to a backend

Couldn't connect to a server on port 8888.
```

Testing:

```bash
curl -I http://localhost:8888/
```

Result:

```text
curl: (1) Received HTTP/0.9 when not allowed
```

HTTPS test:

```bash
curl -k -I https://localhost:8888/
```

Result:

```text
HTTP/1.1 401 Unauthorized
```

Interpretation:

Warpgate was responding through HTTPS, not plain HTTP.

Solution:

Introduce Nginx as a reverse proxy and expose port 8080 to Cloud Shell Web Preview.

**Lesson learned:** Reverse proxies can bridge different protocol requirements. Always verify the protocol used by both the client and backend.

### Problem 5 — Incorrect Admin Password

Warpgate log:

```text
Authentication failed
username=admin
reason=invalid credential
```

The administrator password was forgotten.

Solution:

Use the recovery utility:

```bash
docker compose stop warpgate

docker compose run --rm --no-deps warpgate recover-access
```

Select:

```text
User: admin
```

Enter a new password and confirm the recovery operation.

Warpgate reported:

```text
INFO All done. You can now log in
```

**Lesson learned:** Password recovery does not necessarily require deleting the database or rebuilding the environment.

### Problem 6 — Temporary IP Block

After five failed login attempts, Warpgate reported:

```text
IP blocked
duration_minutes=30
```

The login attempts came through the Nginx container.

Warpgate saw the proxy as the client IP, so repeated failed logins could block the shared proxy address.

**Lesson learned:**

- PAM systems need brute-force protection.
- Reverse proxy IP handling affects security monitoring.
- Repeated login attempts can trigger temporary account-access restrictions.
- Password recovery and IP-block expiration are separate issues.

In this deployment, the login interface was accessible, but successful authentication had not yet been verified when the workshop was documented.

## 7. Useful Diagnostic Commands

### Container Status

```bash
docker compose ps
```

### Warpgate Logs

```bash
docker compose logs --tail=50 warpgate
```

### Nginx Logs

```bash
docker compose logs --tail=50 nginx
```

### Linux SSH Status

```bash
docker compose exec linux-server \
  bash -lc 'ss -lntp | grep ":22 "'
```

### Test Warpgate HTTPS

```bash
curl -k -I https://localhost:8888/
```

### Test Nginx

```bash
curl -I http://localhost:8080/
```

## 8. Security Considerations

This is a demonstration environment, not a production PAM deployment.

Important limitations:

1. Static demonstration credentials.
2. Passwordless sudo for the demo user.
3. Self-generated TLS certificates.
4. Nginx upstream certificate verification disabled.
5. SQLite database.
6. No integration with corporate identity management.
7. No production-grade high availability.
8. No production secrets management.

For a production deployment, implement appropriate certificate validation, identity integration, access policies, secrets management, network restrictions, monitoring, backups, and high availability.

## 9. Workshop Exercises

After successfully accessing the Warpgate dashboard, participants should complete the following exercises:

| Exercise | Objective |
|---|---|
| Register Linux target | Understand target management |
| Create user accounts | Understand identity and access management |
| Assign target permissions | Understand role-based access |
| Connect using SSH | Demonstrate privileged access |
| Execute sudo commands | Demonstrate privileged operations |
| Enable session recording | Understand activity monitoring |
| Review recorded sessions | Understand auditability |
| Investigate failed logins | Understand security monitoring |

## 10. Key Takeaways

The workshop demonstrates several important infrastructure and security concepts.

**Infrastructure**

- Docker containerization
- Docker Compose networking
- Linux filesystem permissions
- Port mapping
- Reverse proxy architecture
- TLS and HTTPS

**Cybersecurity**

- Privileged Access Management
- SSH bastion architecture
- Authentication
- Brute-force protection
- Session recording
- Audit trails
- Administrative password recovery

**Operational troubleshooting**

A successful deployment is not simply about running containers.

We need to understand the complete request path:

```text
Browser
   |
   v
Cloud Shell Web Preview
   |
   v
Nginx
   |
   v
Warpgate
   |
   v
Authentication
   |
   v
Managed SSH Target
```

Each layer has its own configuration, security controls, and potential failure modes.

---

## Final Workshop Reflection

**Failed deployment is still a lesson.**

During this workshop, we encountered several real-world problems:

- Filesystem permission errors.
- Interrupted initialization.
- Host port conflicts.
- HTTPS reverse proxy challenges.
- Forgotten administrator credentials.
- Brute-force protection and temporary IP blocking.

These are not merely obstacles. They are practical examples of the operational challenges that infrastructure engineers and security administrators face.

Understanding how to diagnose and resolve these issues is just as important as understanding how to deploy the software.

**The objective is not merely to make the system work. The objective is to understand why it works, why it fails, and how to recover it.**

Project repository:

https://github.com/priandoyo/warpgate
