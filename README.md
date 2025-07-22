# Ghost Blog Automation Setup

## Initial Setup (New Droplet)

### Get the IP address of the current / old droplet

```bash
doctl compute droplet list --format ID,Name,PublicIPv4,Status
```

### Remove old IP from ~/.ssh/known_hosts

```bash
ssh-keygen -R <old IP>
```

#### Get the name and ID of the SSH key

```bash
doctl compute ssh-key list
```

### Destroy old VM

```bash
doctl compute droplet delete homedevbox-ghost
```

### Provision new VM

```bash
doctl compute droplet create homedevbox-ghost \
  --image ubuntu-22-04-x64 \
  --size s-1vcpu-2gb \
  --region fra1 \
  --ssh-keys 36:d2:d8:a4:72:45:62:7c:75:3c:f4:b8:d5:a8:43:dd \
  --wait
```

#### Check provisioned VM to get the new IP address

```bash
doctl compute droplet list --format ID,Name,PublicIPv4,Status
```

### Add new IP to ~/.ssh/config

```bash
sed -i '' 's/<old IP>/<new IP>/' ~/.ssh/config
```

```bash
Host do-droplet
    HostName <new IP>  
    User akora
    IdentityFile ~/.ssh/do-droplet-key
```

### Update inventory with new IP

```bash
[droplets]
do-droplet ansible_host=<new IP> ansible_python_interpreter=/usr/bin/python3 ansible_ssh_private_key_file=~/.ssh/do-droplet-key

```

---

## 🚀 PHASE 1: Fresh Installation (Root Access)

> **Note**: These commands connect as `root` user for initial setup

## Test Connection

```bash
ansible all -i inventory -m ping --private-key ~/.ssh/do-droplet-key
```

## Full Deployment Sequence

### 1. Baseline Setup (User + System)

```bash
ansible-playbook -i inventory playbooks/baseline.yml --private-key ~/.ssh/do-droplet-key
```

### 2. Install MySQL Database

```bash
ansible-playbook -i inventory playbooks/mysql.yml --private-key ~/.ssh/do-droplet-key
```

### 3. Install Node.js 20.x LTS

```bash
ansible-playbook -i inventory playbooks/nodejs.yml --private-key ~/.ssh/do-droplet-key
```

### 4. Install Ghost Blog

```bash
ansible-playbook -i inventory playbooks/ghost.yml --private-key ~/.ssh/do-droplet-key
```

### 5. Install Nginx Reverse Proxy

```bash
ansible-playbook -i inventory playbooks/nginx.yml --private-key ~/.ssh/do-droplet-key
```

### 6. Configure Firewall Security

```bash
ansible-playbook -i inventory playbooks/firewall.yml --private-key ~/.ssh/do-droplet-key
```

### 7. Harden SSH Security (⚠️ FINAL STEP)

```bash
ansible-playbook -i inventory playbooks/ssh-security.yml --private-key ~/.ssh/do-droplet-key
```

> **⚠️ WARNING**: After SSH hardening, root login is disabled. Use Phase 2 commands below.

## 🌐 Cloudflare DNS Setup Requirements

**Before accessing your site**, ensure Cloudflare is properly configured:

### DNS Configuration

1. **A Record**: Point `homedevbox.com` to your server IP
2. **Proxy Status**: Enable Cloudflare proxy (orange cloud)
3. **SSL Mode**: Set to "Flexible" in Cloudflare SSL/TLS settings

### DNS Propagation

- DNS changes may take up to 24 hours to propagate globally
- Test with different DNS servers: `dig @1.1.1.1 homedevbox.com`
- For immediate testing, add to `/etc/hosts`: `104.21.43.171 homedevbox.com`

### SSL Configuration

- Ghost uses HTTP backend (configured automatically)
- Cloudflare handles HTTPS termination
- This prevents redirect loops while maintaining security

## 👤 Ghost Admin Panel Access

### Accessing the Admin Panel

Once your Ghost blog is deployed, access the admin panel at:

**<https://homedevbox.com/ghost/>**

### First-Time Setup

**Important**: Ghost requires manual admin account creation for security reasons. The installation process cannot automatically create admin users.

On your first visit, Ghost will guide you through the setup wizard:

1. **Create Admin Account**
   - Enter your admin email and password
   - Choose a strong password for security
   - This is the only way to create the initial admin user

2. **Configure Blog Settings**
   - Set your blog title and description
   - Configure basic site settings
   - Site timezone and language
   - Publication details

3. **Choose Theme** (optional)
   - Select from available themes
   - Customize site appearance

4. **Invite Team Members** (optional)
   - Add additional authors or editors
   - Set user roles and permissions

### Admin Panel Features

- **📝 Posts & Pages**: Create and manage content
- **🎨 Design**: Customize themes and site appearance  
- **⚙️ Settings**: Configure site settings and integrations
- **👥 Members**: Manage subscribers and memberships
- **📊 Analytics**: View site statistics and performance
- **🔧 Labs**: Enable experimental features

---

## 🔒 Security Features

### Built-in Security Hardening

This Ghost installation includes comprehensive security measures:

#### **1. Enhanced Admin Panel Protection**

- **Rate limiting**: 5 requests/min for admin API endpoints
- **Sensitive endpoint protection**: 3 requests/min for authentication/session/users
- **Separate rate limiting zones** for different API types

#### **2. Content Security Policy (CSP)**

- **XSS protection**: Comprehensive CSP headers prevent code injection
- **Resource restrictions**: Controls script, style, image, and font sources
- **Applied to all server blocks** for complete coverage

#### **3. Ghost Configuration Security**

- **Proxy trust**: Proper IP handling behind reverse proxy
- **Spam protection**: 10-minute minimum wait between failed login attempts
- **Built-in CSP**: Additional Ghost-level content security

#### **4. Infrastructure Security**

- **Cloudflare protection**: DDoS mitigation and WAF
- **SSH hardening**: Key-based auth, disabled root login
- **Firewall (UFW)**: Only necessary ports open
- **Database isolation**: Separate Ghost user with minimal privileges
- **Service isolation**: Ghost runs as non-root user

### Security Headers Applied

```http
X-Frame-Options: SAMEORIGIN
X-Content-Type-Options: nosniff
X-XSS-Protection: 1; mode=block
Referrer-Policy: strict-origin-when-cross-origin
Content-Security-Policy: default-src 'self'; script-src 'self' 'unsafe-inline' 'unsafe-eval'; style-src 'self' 'unsafe-inline'; img-src 'self' data: https:; font-src 'self' data:
```

### 🚀 Future Security Enhancements

The following security measures are planned for future implementation:

#### **High Priority**

##### **1. File System Security**

```bash
# Restrict Ghost directory permissions
chown -R ghost:ghost /var/www/ghost
chmod -R 750 /var/www/ghost
chmod 640 /var/www/ghost/config.production.json
```

##### **2. Enhanced Logging & Monitoring**

```nginx
# Enhanced security logging in Nginx
log_format ghost_security '$remote_addr - $remote_user [$time_local] '
                         '"$request" $status $body_bytes_sent '
                         '"$http_referer" "$http_user_agent" '
                         '$request_time $upstream_response_time';

access_log /var/log/nginx/ghost_security.log ghost_security;
```

##### **3. Backup Security**

- **Encrypted backups** of Ghost content and database
- **Offsite storage** (separate from main server)
- **Regular restore testing**
- **Automated backup rotation**

#### **Medium Priority**

##### **4. Advanced Rate Limiting**

```nginx
# Geographic rate limiting
map $geoip_country_code $limit_country {
    default "";
    CN "country";
    RU "country";
}

limit_req_zone $limit_country zone=per_country:1m rate=10r/m;
```

##### **5. Intrusion Detection**

- **Fail2ban** configuration for Ghost-specific attacks
- **Log monitoring** for suspicious patterns
- **Automated IP blocking** for repeated violations

##### **6. SSL/TLS Hardening**

```nginx
# Advanced SSL configuration (when not using Cloudflare)
ssl_protocols TLSv1.2 TLSv1.3;
ssl_ciphers ECDHE-RSA-AES256-GCM-SHA512:DHE-RSA-AES256-GCM-SHA512;
ssl_prefer_server_ciphers off;
ssl_session_cache shared:SSL:10m;
ssl_session_timeout 10m;
```

#### **Low Priority**

##### **7. Content Validation**

- **File upload restrictions** (if uploads enabled)
- **Content scanning** for malicious code
- **Theme/plugin security auditing**

##### **8. Advanced Monitoring**

- **Performance monitoring** with alerts
- **Security event correlation**
- **Automated threat response**

##### **9. Compliance Features**

- **GDPR compliance** tools
- **Audit logging** for administrative actions
- **Data retention policies**

### 📝 Implementation Notes

- **Priority order**: Implement high-priority items first
- **Testing required**: All changes should be tested in staging
- **Documentation**: Update this README when implementing
- **Automation**: Consider Ansible playbooks for repeatable deployment

### 🔗 Security Resources

- [Ghost Security Guide](https://ghost.org/docs/security/)
- [Nginx Security Best Practices](https://nginx.org/en/docs/)
- [OWASP Web Security](https://owasp.org/)
- [Cloudflare Security Features](https://www.cloudflare.com/security/)

---

## 🔒 PHASE 2: Post-Hardening Operations (User Access)

> **Note**: After SSH hardening, all commands must use `-u akora` (root login disabled)

## Test Connection (Post-Hardening)

```bash
ansible all -i inventory -m ping --private-key ~/.ssh/do-droplet-key -u akora
```

## Site Management Commands

### Get Ghost Status

```bash
ansible all -i inventory -m shell -a "systemctl status ghost_homedevbox-com" --private-key ~/.ssh/do-droplet-key -u akora
```

### Restart Ghost Service

```bash
ansible all -i inventory -m shell -a "sudo systemctl restart ghost_homedevbox-com" --private-key ~/.ssh/do-droplet-key -u akora
```

### View Ghost Logs

```bash
ansible all -i inventory -m shell -a "sudo journalctl -u ghost_homedevbox-com -f --lines=50" --private-key ~/.ssh/do-droplet-key -u akora
```

### Check Ghost Version

```bash
ansible all -i inventory -m shell -a "cd /var/www/ghost && ghost version" --private-key ~/.ssh/do-droplet-key -u akora
```

## Ghost Management

### Update Ghost to Latest Version

```bash
# Stop Ghost service
ansible all -i inventory -m shell -a "sudo systemctl stop ghost_homedevbox-com" --private-key ~/.ssh/do-droplet-key -u akora

# Update Ghost
ansible all -i inventory -m shell -a "cd /var/www/ghost && ghost update" --private-key ~/.ssh/do-droplet-key -u akora

# Start Ghost service
ansible all -i inventory -m shell -a "sudo systemctl start ghost_homedevbox-com" --private-key ~/.ssh/do-droplet-key -u akora
```

### Backup Ghost Content

```bash
# Export Ghost data
ansible all -i inventory -m shell -a "cd /var/www/ghost && ghost export" --private-key ~/.ssh/do-droplet-key -u akora

# Backup content directory
ansible all -i inventory -m shell -a "sudo tar -czf /tmp/ghost-content-backup-$(date +%Y%m%d).tar.gz /var/www/ghost/content" --private-key ~/.ssh/do-droplet-key -u akora
```

## Theme Management

### Install a Custom Theme

```bash
# Download theme to themes directory
ansible all -i inventory -m shell -a "cd /var/www/ghost/content/themes && wget https://github.com/TryGhost/Casper/archive/main.zip" --private-key ~/.ssh/do-droplet-key -u akora

# Extract and set permissions
ansible all -i inventory -m shell -a "cd /var/www/ghost/content/themes && unzip main.zip && chown -R akora:akora Casper-main" --private-key ~/.ssh/do-droplet-key -u akora

# Restart Ghost to recognize new theme
ansible all -i inventory -m shell -a "sudo systemctl restart ghost_homedevbox-com" --private-key ~/.ssh/do-droplet-key -u akora
```

## Security Enhancements

### Security Measures (Already Implemented)

#### VM Level Security

- ✅ **SSH Key Authentication**: Password authentication disabled *(VM level)*
- ✅ **Firewall Protection**: UFW configured with minimal open ports *(VM level)*
- ✅ **Domain-Only Access**: IP access blocked, redirects to domain *(VM level - Nginx)*

#### Ghost Application Security

- ✅ **Admin Rate Limiting**: Ghost admin interface protected by Nginx rate limiting *(Application level)*
- ✅ **Secure Configuration**: Ghost config file permissions restricted to owner only *(Application level)*
- ✅ **Process Isolation**: Ghost runs as non-root user with systemd security features *(Application level)*
- ✅ **Database Security**: Dedicated Ghost database user with limited privileges *(Application level)*
- ✅ **Content Security**: Ghost content directory properly secured *(Application level)*

#### External Service Security

- ✅ **HTTPS Termination**: Cloudflare provides SSL/TLS encryption *(External service)*

#### Additional Security Recommendations

1. **Strong Admin Password**: Use a password manager with 20+ character passwords
2. **Limited Admin Access**: Only log in when necessary, log out immediately
3. **Regular Updates**: Monitor and apply security updates promptly
4. **Access Logs**: Monitor `/var/log/nginx/ghost_access.log` for suspicious activity
5. **Backup Strategy**: Regular automated backups of database and content

## System Maintenance

### Update Ghost Core

```bash
# Stop Ghost service
ansible all -i inventory -m shell -a "sudo systemctl stop ghost_homedevbox-com" --private-key ~/.ssh/do-droplet-key -u akora

# Update Ghost
ansible all -i inventory -m shell -a "cd /var/www/ghost && ghost update" --private-key ~/.ssh/do-droplet-key -u akora

# Start Ghost service
ansible all -i inventory -m shell -a "sudo systemctl start ghost_homedevbox-com" --private-key ~/.ssh/do-droplet-key -u akora
```

### Database Backup

```bash
# MySQL backup
ansible all -i inventory -m shell -a "mysqldump -u root -proot_password_123 ghost_production | gzip > /tmp/ghost-db-backup-$(date +%Y%m%d-%H%M%S).sql.gz" --private-key ~/.ssh/do-droplet-key -u akora

# Content backup
ansible all -i inventory -m shell -a "sudo tar -czf /tmp/ghost-content-backup-$(date +%Y%m%d-%H%M%S).tar.gz /var/www/ghost/content" --private-key ~/.ssh/do-droplet-key -u akora
```

---

## 📋 Command Pattern Summary

**Phase 1 (Fresh Install)**: `ansible-playbook ... --private-key ~/.ssh/do-droplet-key`

**Phase 2 (Post-Hardening)**: `ansible ... --private-key ~/.ssh/do-droplet-key -u akora`

**For Ghost operations**: `ansible ... --private-key ~/.ssh/do-droplet-key -u akora`

### ⚠️ Critical Ghost Notes

**Ghost CLI**: Always run Ghost CLI commands from the `/var/www/ghost` directory as the `akora` user.

**Service Management**: Use `sudo systemctl` commands for managing the Ghost service.

**Example**:

```bash
# ✅ CORRECT - Ghost CLI commands
ansible ... -u akora -m shell -a "cd /var/www/ghost && ghost version"

# ✅ CORRECT - Service management
ansible ... -u akora -m shell -a "sudo systemctl restart ghost_homedevbox-com"
```

---

## 🧪 Testing & Verification

### Verification

**Re-run playbooks for verification** (Ansible idempotency ensures safe re-execution):

```bash
# Verify Node.js installation
ansible-playbook -i inventory playbooks/nodejs.yml --private-key ~/.ssh/do-droplet-key

# Verify MySQL database
ansible-playbook -i inventory playbooks/mysql.yml --private-key ~/.ssh/do-droplet-key

# Verify Nginx reverse proxy
ansible-playbook -i inventory playbooks/nginx.yml --private-key ~/.ssh/do-droplet-key

# Verify complete Ghost setup
ansible-playbook -i inventory playbooks/ghost.yml --private-key ~/.ssh/do-droplet-key
```

### Manual Verification

1. **Ghost Admin Setup**: Visit `https://homedevbox.com/ghost/` to create your admin account (required manual step)
2. **Blog Frontend**: Visit `http://YOUR_SERVER_IP` to see your blog
3. **Service Status**: Check `systemctl status ghost_homedevbox-com`
4. **Logs**: Monitor with `journalctl -u ghost_homedevbox-com -f`

---

## 🚀 Quick Start Summary

```bash
# 1. Initial setup
ansible-playbook -i inventory playbooks/baseline.yml --private-key ~/.ssh/do-droplet-key

# 2. Install stack
ansible-playbook -i inventory playbooks/mysql.yml --private-key ~/.ssh/do-droplet-key
ansible-playbook -i inventory playbooks/nodejs.yml --private-key ~/.ssh/do-droplet-key
ansible-playbook -i inventory playbooks/ghost.yml --private-key ~/.ssh/do-droplet-key
ansible-playbook -i inventory playbooks/nginx.yml --private-key ~/.ssh/do-droplet-key

# 3. Security hardening
ansible-playbook -i inventory playbooks/firewall.yml --private-key ~/.ssh/do-droplet-key
ansible-playbook -i inventory playbooks/ssh-security.yml --private-key ~/.ssh/do-droplet-key

# 4. Verify deployment (optional)
ansible-playbook -i inventory playbooks/ghost.yml --private-key ~/.ssh/do-droplet-key
```

**🎉 Your Ghost blog is ready at `http://YOUR_SERVER_IP`!**

---
