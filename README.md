# VPC personalizada e servidor web na AWS

![AWS](https://img.shields.io/badge/AWS-VPC%20%7C%20EC2-FF9900?logo=amazonwebservices&logoColor=white)
![Amazon Linux](https://img.shields.io/badge/Amazon%20Linux-2023-232F3E?logo=linux&logoColor=white)
![Bash](https://img.shields.io/badge/Shell-Bash-4EAA25?logo=gnubash&logoColor=white)
![Apache](https://img.shields.io/badge/Apache-httpd-D22128?logo=apache&logoColor=white)
![Status](https://img.shields.io/badge/laborat%C3%B3rio-1%2F1-brightgreen)

Laboratório da **Escola da Nuvem** em que construí, pelo Console da AWS, uma rede privada (Amazon VPC) com sub-redes públicas e privadas em duas zonas de disponibilidade, roteamento por Internet Gateway e NAT Gateway, um grupo de segurança e uma instância EC2 que se configura sozinha como servidor web por meio de um script de *user data*.

📄 **Relatório completo, com prints de cada etapa:** [`relatorio-vpc-servidor-web.pdf`](relatorio-vpc-servidor-web.pdf)

---

## 🎯 Objetivo

Atender ao pedido de um cliente fictício: montar uma rede personalizada na AWS, seguindo um diagrama de arquitetura definido, e publicar nela um servidor web acessível pela internet.

## ✅ Requisitos

- Criar uma VPC `10.0.0.0/16` com Internet Gateway, NAT Gateway e duas tabelas de rota.
- Ter 4 sub-redes: uma pública e uma privada em cada uma de duas zonas de disponibilidade.
- Associar cada sub-rede à tabela de rota correta.
- Criar um grupo de segurança que libere apenas HTTP (porta 80) na entrada.
- Iniciar uma instância EC2 numa sub-rede pública que instale e publique um site automaticamente.
- Validar o servidor pelo navegador.

## 🧰 Ambiente

| Item | Valor |
|---|---|
| Provedor | Amazon Web Services (laboratório da Escola da Nuvem) |
| Região | `us-west-2` (Oregon), zonas `us-west-2a` e `us-west-2b` |
| Serviços | Amazon VPC e Amazon EC2 |
| Instância | `t3.micro`, par de chaves `vockey` |
| Sistema operacional | Amazon Linux 2023 |
| Acesso | Console de Gerenciamento da AWS (SSH pelo PuTTY só para diagnóstico) |

## 🏗️ Arquitetura

![Diagrama da arquitetura](diagrama-arquitetura.png)

| Recurso | CIDR / configuração | Zona | Tabela de rota |
|---|---|---|---|
| Lab VPC | `10.0.0.0/16` | us-west-2 | – |
| Public Subnet 1 | `10.0.0.0/24` (NAT Gateway) | us-west-2a | Public Route Table |
| Private Subnet 1 | `10.0.1.0/24` | us-west-2a | Private Route Table |
| Public Subnet 2 | `10.0.2.0/24` (Web Server 1) | us-west-2b | Public Route Table |
| Private Subnet 2 | `10.0.3.0/24` | us-west-2b | Private Route Table |

| Tabela de rota | Destino | Alvo |
|---|---|---|
| Public Route Table | `10.0.0.0/16` · `0.0.0.0/0` | local · Internet Gateway |
| Private Route Table | `10.0.0.0/16` · `0.0.0.0/0` | local · NAT Gateway |

**Web Security Group:** entrada HTTP 80 de `0.0.0.0/0`; saída para todo o tráfego.

## ⚙️ Como funciona

- **Sub-rede pública × privada:** o que define uma sub-rede é a tabela de rota associada a ela, e não o nome. A pública tem rota `0.0.0.0/0` para o Internet Gateway; a privada só sai para a internet pelo NAT Gateway, que bloqueia conexões iniciadas de fora.
- **Duas zonas de disponibilidade:** se uma zona falhar, a outra continua disponível. É a base da alta disponibilidade.
- **Grupo de segurança stateful:** a resposta de uma conexão que entrou sai automaticamente. Só a porta 80 fica aberta para a internet.
- **User data:** o script [`user-data.sh`](user-data.sh) roda uma única vez, como root, no primeiro boot. Ele instala Apache e PHP, baixa a aplicação de exemplo do laboratório, descompacta em `/var/www/html/` e liga o Apache.

### Adaptação para o Amazon Linux 2023

O roteiro original usava **Amazon Linux 2**, que não estava mais disponível no ambiente. Mantive a AMI oficial atual e adaptei o script:

| Roteiro (AL2) | Este projeto (AL2023) |
|---|---|
| `yum install` | `dnf install` |
| pacote `mysql` | `mariadb105` (o `mysql` não existe no AL2023 e faria o `dnf` cancelar toda a instalação) |
| – | `wget` e `unzip` instalados explicitamente |
| `chkconfig` / `service` | `systemctl enable` / `systemctl start` |

## ▶️ Como executar

1. **VPC:** em VPC → *Criar VPC* → *VPC e muito mais*: CIDR `10.0.0.0/16`, 1 AZ, 1 sub-rede pública (`10.0.0.0/24`), 1 privada (`10.0.1.0/24`), NAT Gateway em 1 AZ, sem endpoints. Nomes: `Lab VPC`, `Public Subnet 1`, `Private Subnet 1`, `Public Route Table`, `Private Route Table`.
2. **Sub-redes adicionais:** `Public Subnet 2` (`10.0.2.0/24`) e `Private Subnet 2` (`10.0.3.0/24`) na Lab VPC, zona `us-west-2b`.
3. **Associações:** Public Subnet 2 → Public Route Table; Private Subnet 2 → Private Route Table.
4. **Grupo de segurança:** `Web Security Group` na Lab VPC, entrada HTTP de Anywhere-IPv4. Mantenha a regra de saída padrão (*All traffic*).
5. **Instância EC2:** `Web Server 1`, Amazon Linux 2023, `t3.micro`, Lab VPC, Public Subnet 2, IP público habilitado, Web Security Group. Em *Detalhes avançados*, metadados em *V1 and V2 (token optional)* e o conteúdo de [`user-data.sh`](user-data.sh) no campo *User data*.
6. **Teste:** quando a instância passar nas verificações de status, abra `http://<DNS-ou-IP-público>` no navegador.

## 🔎 Troubleshooting

No primeiro teste, o navegador retornou **conexão recusada** (`ERR_CONNECTION_REFUSED`). Isso indica que o pacote chegou à instância, mas nada escutava na porta 80. O diagnóstico, em camadas:

1. **Get system log** mostrou que o `dnf` não conseguiu baixar pacotes (`Curl error (28): Timeout`). Sem pacotes, não havia Apache.
2. A **rota** `0.0.0.0/0 → igw` e a **Network ACL** da sub-rede estavam corretas.
3. Com SSH liberado **temporariamente só para o meu IP**, confirmei pelo PuTTY que a instância não abria nenhuma conexão de saída (nem para `aws.amazon.com`).
4. **Causa:** a regra de **saída** do grupo de segurança estava limitada a HTTP (80). Repositórios, S3 e sites usam HTTPS (443).
5. **Correção:** restaurei a saída para *All traffic* e reexecutei o user data guardado pelo cloud-init, sem recriar a instância:

```bash
curl -I --max-time 10 https://aws.amazon.com             # testa a saída (HTTP/2 200)
sudo bash /var/lib/cloud/instance/scripts/part-001      # reexecuta o user data
```

Por fim, removi a regra SSH temporária.

## 🏁 Resultado

- Servidor web no ar, exibindo o Instance ID e a zona `us-west-2b`.
- Web Server 1 em *Running*, com todas as verificações de status aprovadas.
- Entrada do grupo de segurança só com HTTP.
- Laboratório enviado com nota **1/1**.

## 📚 Conceitos praticados

- **Redes na AWS:** VPC, blocos CIDR, sub-redes públicas e privadas, zonas de disponibilidade.
- **Roteamento:** tabelas de rota, rota `local`, `0.0.0.0/0`, tabela principal e associações explícitas.
- **Gateways:** Internet Gateway e NAT Gateway.
- **Segurança:** Security Groups stateful (entrada e saída), Network ACL, menor privilégio.
- **EC2:** AMI, tipo de instância, IP público, user data, cloud-init, serviço de metadados (IMDS).
- **Linux:** `dnf`, `wget`, `unzip`, `systemctl`, `curl`, Apache e PHP.
- **Troubleshooting:** timeout × conexão recusada, logs do sistema, diagnóstico em camadas.

## 📁 Estrutura do repositório

```
aws-vpc-servidor-web/
├── README.md                        # este arquivo
├── user-data.sh                     # script de inicialização da instância EC2
├── diagrama-arquitetura.png         # diagrama da arquitetura
└── relatorio-vpc-servidor-web.pdf   # relatório completo com prints
```

> 🔒 **Segurança:** nos prints, o IP público, o número da conta AWS e o identificador do laboratório foram ocultados. Nenhuma chave (`.ppk`/`.pem`) ou credencial faz parte deste repositório. O ambiente do laboratório é temporário e foi encerrado.

---

**Matheus Antero** · Escola da Nuvem · [github.com/Anterosuehtam](https://github.com/Anterosuehtam)
