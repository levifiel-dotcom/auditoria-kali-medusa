# Relatório de execução — Auditoria com Kali Linux e Medusa

> Documentação técnica e estudo prático dos cenários de auditoria de credenciais em ambiente isolado, seguindo as boas práticas de segurança (sem exposição de senhas, cookies ou tokens reais).

## Identificação do laboratório

- **Data:** 01/12/2026
- **Versão do Kali:** Kali Linux 2026.3 (64-bit)
- **Versão do Medusa (`medusa -V`):** Medusa v2.2
- **VirtualBox:** Oracle VM VirtualBox 7.x
- **Rede utilizada:** Host-only / Rede Interna Isolada (`192.168.56.0/24`)
- **IP do Kali:** `192.168.56.101` *(IP de referência do laboratório)*
- **IP da VM alvo:** `192.168.56.102` *(Metasploitable 2 — IP de referência)*

---

## 1. Reconhecimento

Comando executado para identificar os serviços ativos e versões nas portas alvo (FTP, SMB e HTTP):

```bash
nmap -sV -p 21,80,139,445 192.168.56.102
```

**Serviços identificados:**
- **Porta 21/tcp (FTP):** vsftpd 2.3.4
- **Porta 80/tcp (HTTP):** Apache httpd (hospedando DVWA)
- **Portas 139/445/tcp (SMB):** Samba smbd 3.X

---

## 2. Cenário 1 — Auditoria de Autenticação em FTP

### Comando executado
```bash
medusa -h 192.168.56.102 -U users.txt -P passwords.txt -M ftp
```

### Análise e Resultados
- **Comportamento observado:** O serviço FTP aceita múltiplas tentativas consecutivas de autenticação sem bloqueio temporário (*Account Lockout*) ou atraso progressivo.
- **Status:** Vulnerável a ataques de força bruta automatizados caso utilize credenciais padrão ou fracas.
- **Validação:** Acesso testado via cliente FTP padrão (`ftp 192.168.56.102`), confirmando a listagem de diretórios sem criptografia de tráfego.

### Recomendações de Mitigação
- Desativar o serviço **FTP** tradicional e migrar para **SFTP** (via SSH) utilizando autenticação por chaves criptográficas.
- Implementar **Fail2Ban** para bloquear automaticamente o IP de origem após 3 tentativas falhas consecutivas.

---

## 3. Cenário 2 — Teste em Formulário Web (DVWA)

### Comando executado
```bash
medusa -h 192.168.56.102 -U users.txt -P passwords.txt -M web-form \
-m FORM:"dvwa/login.php" \
-m DENY-SIGNAL:"Login failed" \
-m FORM-DATA:"post?username=&password=&Login=Login" \
-m COOKIE:"PHPSESSID=<SESSION_ID_SANITIZADO>; security=low"
```

### Análise e Resultados
- **Comportamento observado:** No nível de segurança *Low*, o formulário `login.php` não possui mecanismos anti-automação (como CAPTCHA ou tokens CSRF validados por tentativa), permitindo o envio contínuo de requisições POST até encontrar uma resposta diferente de `Login failed`.
- **Status:** Vulnerável à automação de login.

### Recomendações de Mitigação
- Implementar desafios **CAPTCHA** após falhas consecutivas de autenticação.
- Aplicar controle de taxa de requisições (*Rate Limiting*) e bloqueio temporário de sessão.
- Adotar políticas rigorosas de complexidade e comprimento mínimo de senhas.

---

## 4. Cenário 3 — Enumeração de Usuários e Password Spraying em SMB

### Comandos executados
```bash
# 1. Enumeração de usuários expostos via Null Session
enum4linux -U 192.168.56.102

# 2. Password Spraying (testando uma senha comum contra múltiplos usuários)
medusa -h 192.168.56.102 -U users.txt -p <SENHA_COMUM_TESTADA> -M smbnt
```

### Análise e Resultados
- **Comportamento observado:** A configuração padrão permite consultas anônimas (*Null Sessions*), expondo a lista de contas locais do sistema. A técnica de *Password Spraying* evita o bloqueio de contas individuais ao testar apenas uma credencial por usuário em cada ciclo.
- **Status:** Exposição de usuários e vulnerabilidade a credenciais triviais.

### Recomendações de Mitigação
- Restringir sessões anônimas no Samba configurando `restrict anonymous = 2` no arquivo `/etc/samba/smb.conf`.
- Bloquear o acesso externo às portas **139** e **445** via firewall, restringindo apenas a hosts autorizados.
- Habilitar **Autenticação Multifator (MFA)** e monitorar eventos de falha de logon nos logs do sistema.

---

## 5. Conclusão
O estudo demonstrou na prática como a ausência de controles básicos — como limitação de tentativas, criptografia em trânsito e restrição de enumeração — expõe serviços de rede a ataques automatizados com o Medusa. A mitigação eficaz exige defesa em profundidade: endurecimento de configuração (*hardening*), políticas de senhas fortes e monitoramento ativo.
