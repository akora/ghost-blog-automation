#!/bin/bash
# Ghost Installation Status Check
# Usage: ./check-ghost-status.sh

echo "🔍 Checking Ghost Installation Status..."
echo "========================================"

# Check Ghost service status using Ghost CLI
echo "📊 Ghost Service Status:"
ansible do-droplet -i inventory -m shell -a "cd /var/www/ghost && sudo -u akora ghost ls || echo 'Ghost CLI not available'" --private-key ~/.ssh/do-droplet-key -u akora

echo ""
echo "🌐 Ghost Process Information:"
ansible do-droplet -i inventory -m shell -a "ps aux | grep -E '(node.*ghost|ghost)' | grep -v grep || echo 'No Ghost processes found'" --private-key ~/.ssh/do-droplet-key -u akora

echo ""
echo "🔧 Ghost CLI Status:"
ansible do-droplet -i inventory -m shell -a "cd /var/www/ghost && sudo -u akora ghost ls || echo 'Ghost CLI not available or no running instances'" --private-key ~/.ssh/do-droplet-key -u akora

echo ""
echo "📁 Ghost Installation Info:"
ansible do-droplet -i inventory -m shell -a "cd /var/www/ghost && sudo -u akora ghost version || echo 'Ghost CLI not available'" --private-key ~/.ssh/do-droplet-key -u akora

echo ""
echo "🎨 Available Themes:"
ansible do-droplet -i inventory -m shell -a "ls -la /var/www/ghost/content/themes/ 2>/dev/null || echo 'Themes directory not found'" --private-key ~/.ssh/do-droplet-key -u akora

echo ""
echo "🔗 Ghost Configuration:"
ansible do-droplet -i inventory -m shell -a "cd /var/www/ghost && sudo -u akora ghost config url || echo 'Ghost config not available'" --private-key ~/.ssh/do-droplet-key -u akora

echo ""
echo "🌍 Web Connectivity Test:"
ansible do-droplet -i inventory -m shell -a "curl -I http://localhost:2368 | head -5" --private-key ~/.ssh/do-droplet-key -u akora

echo ""
echo "🔒 Security Headers Test:"
ansible do-droplet -i inventory -m shell -a "curl -I https://homedevbox.com | grep -E '(x-frame-options|x-content-type-options|content-security-policy)'" --private-key ~/.ssh/do-droplet-key -u akora

echo ""
echo "📊 System Resources:"
ansible do-droplet -i inventory -m shell -a "free -h && echo '---' && df -h /var/www/ghost" --private-key ~/.ssh/do-droplet-key -u akora

echo ""
echo "✅ Status check complete!"
