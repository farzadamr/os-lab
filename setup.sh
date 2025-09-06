set -e

echo "[+] Updating system..."
sudo apt update -y && sudo apt upgrade -y

echo "[+] Installing nginx, bind9 and mariadb..."
sudo apt install -y nginx bind9 mariadb-server mariadb-client

#  Nginx Setup
echo "[+] Configuring Nginx..."
sudo mkdir -p /var/www/welcome
echo "<!DOCTYPE html>
<html>
<head><title>Welcome Page</title></head>
<body>
<h1>Welcome to My Test Server</h1>
<p>If you see this page, Nginx is working correctly!</p>
</body>
</html>" | sudo tee /var/www/welcome/index.html

sudo chown -R www-data:www-data /var/www/welcome

# Nginx server block
NGINX_CONF="/etc/nginx/sites-available/welcome"
echo "server {
    listen 80;
    server_name welcome.local;

    root /var/www/welcome;
    index index.html;

    location / {
        try_files \$uri \$uri/ =404;
    }
}" | sudo tee $NGINX_CONF

sudo ln -s /etc/nginx/sites-available/welcome /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl restart nginx

#  DNS Setup
echo "[+] Configuring Bind9 DNS..."

ZONE="welcome.local"
ZONE_FILE="/etc/bind/db.welcome.local"

# Add zone config
echo "zone \"$ZONE\" {
    type master;
    file \"$ZONE_FILE\";
};" | sudo tee -a /etc/bind/named.conf.local

# Create zone file
sudo cp /etc/bind/db.local $ZONE_FILE
sudo sed -i "s/localhost./$ZONE./" $ZONE_FILE
sudo sed -i "s/127.0.0.1/$(hostname -I | awk '{print $1}')/" $ZONE_FILE
sudo sed -i "s/::1/#::1/" $ZONE_FILE

sudo systemctl restart bind9


#  MariaDB Setup

echo "[+] Configuring MariaDB..."
sudo systemctl enable mariadb
sudo systemctl start mariadb

# Create test database and user
DB_NAME="testdb"
DB_USER="testuser"
DB_PASS="testpass"

sudo mysql -e "CREATE DATABASE IF NOT EXISTS $DB_NAME;"
sudo mysql -e "CREATE USER IF NOT EXISTS '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASS';"
sudo mysql -e "GRANT ALL PRIVILEGES ON $DB_NAME.* TO '$DB_USER'@'localhost';"
sudo mysql -e "FLUSH PRIVILEGES;"

echo "[+] Database $DB_NAME created with user $DB_USER / password $DB_PASS"

echo "=================================================="
echo " Setup Completed!"
echo " Add 'welcome.local' to your /etc/resolv.conf or system DNS settings."
echo " Then open: http://welcome.local"
echo "=================================================="