# Auditoria de Segurança: Força Bruta em Laboratório com Kali Linux e Medusa

> Projeto educacional para estudo de autenticação, auditoria de senhas e medidas defensivas. **Todos os testes devem ocorrer exclusivamente em máquinas próprias, isoladas e com autorização explícita.**

## 1. Objetivo

Construir um laboratório controlado para compreender como tentativas repetidas de autenticação podem comprometer serviços com senhas fracas e como reduzir esse risco. O projeto aborda FTP, autenticação web (DVWA) e SMB.

**Importante:** este repositório fornece roteiro e modelos de registro. Os resultados só devem ser preenchidos depois da execução real dos testes. Não são apresentados resultados fictícios.

## 2. Escopo e regras de segurança

- Alvos permitidos: somente VMs criadas pelo estudante para este laboratório.
- Rede: Host-only ou rede interna do VirtualBox, sem encaminhamento de portas para a Internet.
- Não utilizar endereços públicos, redes corporativas, sistemas de terceiros ou contas reais.
- Começar com wordlists pequenas e baixa taxa de tentativas.
- Interromper o teste se houver instabilidade ou impacto inesperado.
- Não armazenar senhas reais, chaves, cookies ou tokens neste repositório.

## 3. Arquitetura do laboratório

| Máquina | Função | Exemplo de IP |
|---|---|---|
| Kali Linux | Estação de auditoria | `192.168.56.10` |
| Metasploitable 2 | Alvo vulnerável (FTP/SMB) | `192.168.56.101` |
| Kali + DVWA | Aplicação web de treinamento | `http://192.168.56.10/dvwa/` ou endereço configurado |

Os IPs acima são exemplos. Confirme os endereços reais no seu VirtualBox.

### Configuração sugerida no VirtualBox

1. Desligue as VMs.
2. Em **Configurações > Rede**, habilite um adaptador **Host-only** (ou uma rede interna dedicada) nas VMs.
3. Se possível, mantenha um segundo adaptador NAT apenas para atualizações e desligue-o durante os testes.
4. Não use modo Bridge para este laboratório.
5. Inicie as VMs e confirme a conectividade entre elas.

No Kali:
```bash
ip -br address
ip route
```

Identifique o IP do alvo no console da VM Metasploitable:
```bash
ip address
```

Teste somente o endereço do seu alvo:
```bash
ping -c 3 192.168.56.101
```

## 4. Preparação das ferramentas

No Kali:
```bash
sudo apt update
sudo apt install -y medusa nmap smbclient enum4linux-ng
medusa -h
nmap --version
```

Crie uma pasta para os registros:
```bash
mkdir -p ~/auditoria-medusa/evidencias
```

## 5. Reconhecimento do alvo

Faça a descoberta apenas no IP da VM vulnerável:
```bash
nmap -sV -p 21,139,445 192.168.56.101
```

Registre quais portas estão abertas e os serviços/versões identificados. Não presuma que um serviço está vulnerável apenas porque a porta está aberta.

## 6. Cenário A — Auditoria de autenticação FTP

O FTP tradicional pode transmitir credenciais sem criptografia. Em um laboratório vulnerável, verifique primeiro se o serviço está ativo:

```bash
nmap -sV -p 21 192.168.56.101
```

Use a pequena lista didática deste repositório (`wordlists/usuarios-lab.txt` e `wordlists/senhas-lab.txt`). O comando abaixo faz poucas tentativas contra o alvo privado do laboratório:

```bash
medusa -h 192.168.56.101 -U wordlists/usuarios-lab.txt \
  -P wordlists/senhas-lab.txt -M ftp -t 1
```

- `-h`: endereço do host de laboratório.
- `-U`: arquivo de usuários.
- `-P`: arquivo de senhas.
- `-M ftp`: módulo FTP.
- `-t 1`: uma tarefa paralela, reduzindo a carga.

**Validação:** se o teste indicar credenciais válidas, valide manualmente apenas no serviço da VM de laboratório e registre o resultado sem publicar a senha. Não tente combinações adicionais fora do escopo.

## 7. Cenário B — Aplicação web DVWA

O DVWA (Damn Vulnerable Web Application) é uma aplicação deliberadamente vulnerável para treinamento. Instale-o localmente ou em uma VM isolada e configure o nível de segurança conforme as instruções oficiais do projeto.

### Procedimento

1. Abra o DVWA no navegador e autentique-se com a conta de laboratório configurada na instalação.
2. Acesse **DVWA Security** e selecione o nível **Low** somente para a demonstração controlada.
3. Abra o módulo **Brute Force**.
4. Use uma lista curta de usuários/senhas fictícios e observe como a aplicação responde a tentativas incorretas e corretas.
5. Registre o comportamento, mensagens, presença/ausência de bloqueio e tempo de resposta.

### Sobre o Medusa e formulários web

O módulo HTTP do Medusa é voltado a mecanismos de autenticação HTTP suportados pelo módulo; ele não é um substituto universal para automação de formulários POST. Formulários como o DVWA podem utilizar cookies de sessão, parâmetros específicos e tokens anti-CSRF. Por isso, não é correto presumir que um comando genérico do Medusa funcionará no formulário do DVWA.

Para este cenário, use o próprio módulo Brute Force do DVWA para observar o comportamento ou uma ferramenta de teste web apropriada, como o recurso Intruder do Burp Suite Community, em baixa velocidade e exclusivamente no laboratório. Documente os parâmetros e controles observados, sem publicar cookies ou tokens.

## 8. Cenário C — Enumeração e auditoria SMB

Verifique as portas SMB:
```bash
nmap -sV -p 139,445 192.168.56.101
```

Enumere informações disponibilizadas pelo servidor de laboratório:
```bash
enum4linux-ng -A 192.168.56.101
```

Como alternativa, quando disponível:
```bash
smbclient -L //192.168.56.101 -N
```

A enumeração pode revelar nomes de usuários, grupos, compartilhamentos e políticas. A disponibilidade dessas informações depende da configuração do servidor.

### Password spraying em SMB — demonstração controlada

Password spraying consiste em testar uma única senha fraca previamente definida contra um conjunto pequeno de contas, em vez de testar muitas senhas em uma conta. Isso pode reduzir a chance de bloqueio por conta, mas continua sendo uma atividade de autenticação que deve ser autorizada.

Neste laboratório, use no máximo uma senha fictícia e poucos usuários criados especificamente para o exercício. Exemplo de comando com o módulo SMBNT do Medusa:

```bash
medusa -h 192.168.56.101 -U wordlists/usuarios-lab.txt \
  -p 'SenhaDeTeste-Lab-2026' -M smbnt -t 1
```

A senha do exemplo é didática; substitua-a somente por uma credencial fictícia criada para o laboratório. Não use senhas pessoais ou reutilizadas. A sintaxe e o suporte podem variar conforme a versão do módulo instalada; consulte `medusa -M smbnt -q` e a ajuda local antes da execução.

**Validação:** confirme um eventual acesso apenas com uma conta de laboratório e registre o nome da conta de teste, sem registrar a senha.

## 9. Wordlists

As listas em `wordlists/` são pequenas e exclusivamente didáticas. Elas não representam listas reais de credenciais nem devem ser ampliadas para atacar sistemas externos.

## 10. Registro dos resultados

Preencha `RELATORIO.md` após executar cada etapa. Inclua capturas de tela sem credenciais, tokens, endereços públicos ou dados pessoais na pasta `images/`.

## 11. Recomendações de mitigação

- **Senhas:** exigir senhas longas, únicas e não presentes em listas conhecidas; usar gerenciador de senhas e MFA quando possível.
- **Limitação de tentativas:** aplicar rate limiting, atrasos progressivos e bloqueio temporário cuidadosamente calibrado.
- **Monitoramento:** registrar falhas de autenticação, alertar sobre padrões anormais e centralizar logs.
- **FTP:** desabilitar FTP simples; preferir SFTP ou FTPS com configuração segura.
- **SMB:** desabilitar SMBv1, restringir portas 139/445 por firewall, limitar compartilhamentos e permissões, impedir enumeração anônima quando não necessária e manter o sistema atualizado.
- **Aplicações web:** implementar proteção CSRF, limitação de tentativas, MFA, mensagens de erro que não revelem se o usuário existe e monitoramento de eventos.
- **Operação:** separar ambientes de teste e produção e revisar periodicamente as políticas de autenticação.

## 12. Conclusão

O exercício demonstra que serviços expostos, senhas fracas, ausência de limitação de tentativas e configurações permissivas aumentam o risco de comprometimento. A auditoria ética deve ser delimitada, autorizada, reproduzível e acompanhada de recomendações práticas de mitigação.

## 13. Referências

- Kali Linux: https://www.kali.org/
- Medusa: http://www.foofus.net/jmk/medusa/medusa.html
- DVWA: https://github.com/digininja/DVWA
- Nmap Reference Guide: https://nmap.org/book/man.html
- VirtualBox: https://www.virtualbox.org/manual/
- Burp Suite documentation: https://portswigger.net/burp/documentation

## 14. Checklist de entrega

- [ ] Assisti às vídeo-aulas do desafio.
- [ ] Configurei as VMs em rede isolada.
- [ ] Registrei os IPs privados do laboratório.
- [ ] Executei e documentei o reconhecimento.
- [ ] Realizei o cenário FTP (ou documentei a limitação encontrada).
- [ ] Explorei o módulo Brute Force do DVWA.
- [ ] Realizei enumeração SMB e o exercício controlado de password spraying, se suportado.
- [ ] Preenchi `RELATORIO.md` com resultados reais.
- [ ] Removi senhas, tokens e dados sensíveis das evidências.
- [ ] Publiquei o repositório no GitHub e revisei o README.
