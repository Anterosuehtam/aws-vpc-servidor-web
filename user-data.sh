#!/bin/bash
# ------------------------------------------------------------------
# user-data.sh
# Script de inicialização (user data) da instância EC2 "Web Server 1".
# A AWS executa este script uma única vez, como root, no primeiro boot.
#
# Laboratório: Crie a sua VPC e inicie um servidor web (Escola da Nuvem)
# Autor: Matheus Antero · github.com/Anterosuehtam
#
# Versão adaptada para Amazon Linux 2023. O roteiro original usava
# Amazon Linux 2 (yum, mysql, chkconfig e service), mas essa AMI não
# estava mais disponível no ambiente do laboratório.
# ------------------------------------------------------------------

# 1) Instalar o servidor web Apache (httpd), o PHP, o cliente MariaDB
#    (substituto do pacote "mysql" no AL2023), o wget e o unzip.
#    O -y responde "sim" automaticamente às confirmações.
dnf install -y httpd php mariadb105 wget unzip

# 2) Baixar a aplicação de exemplo do laboratório (site em PHP).
wget https://aws-tc-largeobjects.s3.us-west-2.amazonaws.com/CUR-TF-100-RESTRT-1/267-lab-NF-build-vpc-web-server/s3/lab-app.zip

# 3) Descompactar o site na pasta que o Apache publica.
unzip lab-app.zip -d /var/www/html/

# 4) Ligar o Apache em todo boot (enable) e iniciar agora (start).
#    No AL2023 o systemd substitui os antigos chkconfig e service.
systemctl enable httpd
systemctl start httpd
