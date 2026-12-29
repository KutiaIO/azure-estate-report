# AER — Azure Estate Report

> Dashboards HTML do seu ambiente Azure, somente leitura e 100% offline — gerados por um único comando PowerShell.

O **AER** é um módulo PowerShell 7 que conecta no Azure com as suas credenciais, coleta um inventário **somente leitura** do seu tenant através do **Azure Resource Graph** e das **APIs REST do ARM**, e gera um **relatório HTML autocontido** de várias páginas que você abre direto do disco — sem servidor web, sem banco de dados e sem precisar de internet para visualizar.

> 🌐 **English:** veja [README.md](README.md) (versão principal)

**[Site](https://kutia.io/azure-estate-report/pt/)** · **[Guia](https://kutia.io/azure-estate-report/pt/guide.html)** · **[Relatório de exemplo](https://kutia.io/azure-estate-report/sample/)** (em inglês)

[![PowerShell](https://img.shields.io/badge/PowerShell-7.1%2B-5391FE?logo=powershell&logoColor=white)](https://learn.microsoft.com/powershell/)
[![Publish PowerShell Gallery](https://github.com/KutiaIO/azure-estate-report/actions/workflows/publish-powershell-gallery.yml/badge.svg)](https://github.com/KutiaIO/azure-estate-report/actions/workflows/publish-powershell-gallery.yml)
[![Somente leitura](https://img.shields.io/badge/modo-somente%20leitura-2ea44f)](#-seguran%C3%A7a--privacidade)
[![Licença: MIT](https://img.shields.io/badge/licen%C3%A7a-MIT-blue)](#-licen%C3%A7a)

---

## ✨ Destaques

- **Um comando, o ambiente inteiro.** O `Invoke-AerReport` descobre todas as subscriptions que você tem acesso e produz um relatório completo.
- **100% somente leitura.** O AER nunca cria, altera ou exclui nada no Azure. Seguro para rodar em produção.
- **Custo real.** O que o Azure cobrou nos últimos 30 dias por assinatura, serviço e recurso, e quanto cada achado de custo pode economizar, na sua moeda de cobrança ou em dólares.
- **Nota Well-Architected.** Uma nota de 0 a 100 para cada pilar, com a evolução de um relatório para o outro.
- **Todos os detalhes em um clique.** Selecione uma linha para abrir um painel com as propriedades, o custo, o backup, os achados e os recursos ligados ao item.
- **Topologia.** Redes, balanceadores e grupos de recursos em diagramas que exportam para PNG, SVG e draw.io.
- **Um comando para cada achado.** O comando da CLI do Azure que corrige, pronto para copiar, com o risco. O AER não executa nenhum.
- **As suas regras de tags.** Defina as tags que todo recurso precisa ter e veja quais não seguem.
- **Português e inglês.** As páginas, a planilha e o PDF no idioma que você escolher.
- **Saída totalmente offline.** O relatório é HTML/CSS/JS puro com os dados embutidos — compartilhe a pasta, abra numa máquina isolada, anexe a um chamado.
- **Exports executivos em XLSX e PDF.** A página inicial inclui botões para baixar um workbook Excel com dashboard rico e um PDF pronto para compartilhamento.
- **Compare e compartilhe.** Veja o que mudou desde um relatório anterior, ou esconda os nomes reais antes de compartilhar.
- **Rápido.** Os coletores rodam em paralelo no tenant.
- **UI moderna e navegável.** Temas claro e escuro. Experiência multi-página estilo SPA: menu lateral, tabelas com busca/filtros/redimensionamento, menus sanfona contextuais, gráficos de rosca/barras e diagramas interativos (topologia, peering, VM→DCR→destino) com zoom, arrasto e exportação PNG.

## 📊 O que tem no relatório

| Área | Páginas |
|------|---------|
| **Assessment** | Visão geral · Inventário de Recursos · Nota Well-Architected · Cloud Structure (management groups & subscriptions) · Azure Advisor · Custo por assinatura · Mudanças desde um relatório anterior · Todos os serviços (cerca de 100 tipos, com as propriedades) · Saúde do serviço (eventos, descontinuações, chamados de suporte) |
| **Compute** | Virtual Machines · Virtual Machine Scale Sets · Backup · Capacidade e reservas |
| **Databases** | Visão geral · Relacionais (incl. SQL em VM) · NoSQL · Cache · Analytics · Table Storage |
| **Applications** | Visão geral · Web / App Services · Functions & Logic Apps · Containers · API & Integration · AKS |
| **Network** | Visão geral (utilização de IPs, DNS, balanceadores) · Topologia (redes, balanceadores, grupos de recursos) · Virtual Networks (subnets, UDRs, diagrama de peering) · Load Balancers |
| **Observability** | Visão de cobertura · Diagnostic Settings · AMA & Data Collection (diagrama VM→DCR→destino) · Inventário (Log Analytics / App Insights) |
| **Policy** | Visão geral (compliance, assignments por efeito) · Exemptions · Remediation · Conformidade de tags |
| **Security** | Defender for Cloud (cobertura de planos) · Recommendations |
| **Findings** | Otimização de custo (com a economia) · Recomendações de observabilidade · General (gaps de segurança/config) — cada achado com o comando que corrige |

Toda tabela de dados tem busca global, filtros multi-seleção por coluna, ocultar/exibir colunas (persistido), redimensionamento de colunas, paginação, um painel lateral com os detalhes do item e um menu sanfona.

### Exports XLSX e PDF

Além do HTML offline, cada execução gera uma pasta `exports/` dentro do `-OutputPath`:

| Arquivo | Conteúdo |
|---------|----------|
| `exports/aer-report.xlsx` | Workbook Excel com primeira aba **Dashboard**, KPIs executivos, distribuição do estate, painéis de compute, sinais operacionais e abas técnicas/executivas para nota, custo, inventário, findings, comandos de correção, tags, Advisor, Defender, Policy, dados, aplicações e erros de coleta. Há também uma aba para cada serviço, para as regras dos NSGs, rotas e sub-redes, e para saúde do serviço, backup, cotas e reservas. |
| `exports/aer-report.pdf` | Relatório PDF em formato paisagem com capa executiva, métricas principais e páginas tabeladas para nota, custo, tags, inventário, findings de segurança/custo e recomendações do Azure Advisor. |

Os botões para baixar ficam no topo da página de visão geral. Os arquivos são gerados localmente junto com o relatório e não dependem de serviços externos.

---

## 🖼️ Exemplos de saída

Você pode gerar um relatório local de exemplo sem conectar no Azure:

```powershell
Import-Module ./AER.psd1 -Force
Invoke-AerReport -SampleData -OutputPath ./output-test/sample -OpenReport
```

### Em português

Com `-Language pt-BR`:

![Visão geral em português](assets/images/assessment-overview-ptbr.png)

As outras imagens são do relatório em inglês, que é o padrão.

### Assessment

| Visão geral | Inventário |
|-------------|------------|
| ![Visão geral do assessment](assets/images/assessment-overview.png) | ![Inventário de recursos](assets/images/assessment-inventory.png) |

| Cloud Structure | Azure Advisor |
|-----------------|---------------|
| ![Cloud structure](assets/images/assessment-cloudStructure.png) | ![Azure Advisor](assets/images/assessment-advisor.png) |

| Nota Well-Architected | Custo por assinatura |
|-----------------------|----------------------|
| ![Nota Well-Architected](assets/images/assessment-score.png) | ![Custo por assinatura](assets/images/assessment-cost.png) |

| Mudanças | Tema escuro |
|----------|-------------|
| ![Mudanças desde um relatório anterior](assets/images/assessment-changes.png) | ![Visão geral no tema escuro](assets/images/assessment-overview-dark.png) |

| Todos os serviços | Saúde do serviço |
|-------------------|------------------|
| ![Todos os serviços](assets/images/assessment-services.png) | ![Saúde do serviço](assets/images/assessment-health.png) |

### Compute

| Virtual Machines | VM Scale Sets |
|------------------|---------------|
| ![Virtual Machines](assets/images/compute-vm.png) | ![Virtual Machine Scale Sets](assets/images/compute-vmss.png) |

| Detalhes de um item | Backup | Capacidade e reservas |
|---------------------|--------|-----------------------|
| ![Painel com os detalhes de uma máquina virtual](assets/images/compute-details.png) | ![Backup](assets/images/compute-backup.png) | ![Capacidade e reservas](assets/images/compute-capacity.png) |

### Databases

| Visão geral | Relacionais | NoSQL |
|-------------|-------------|-------|
| ![Visão geral de databases](assets/images/databases-overview.png) | ![Databases relacionais](assets/images/databases-relational.png) | ![Databases NoSQL](assets/images/databases-nosql.png) |

| Cache | Analytics | Table Storage |
|-------|-----------|---------------|
| ![Cache](assets/images/databases-cache.png) | ![Analytics](assets/images/databases-analytics.png) | ![Table Storage](assets/images/databases-tableStorage.png) |

### Applications

| Visão geral | Web / App Services | Functions & Logic |
|-------------|--------------------|-------------------|
| ![Visão geral de applications](assets/images/applications-overview.png) | ![Web e App Services](assets/images/applications-webapp.png) | ![Functions e Logic Apps](assets/images/applications-function.png) |

| Containers | API & Integration | AKS |
|------------|-------------------|-----|
| ![Containers](assets/images/applications-container.png) | ![API e Integration](assets/images/applications-api.png) | ![Clusters AKS](assets/images/applications-aks.png) |

### Network

| Visão geral | Virtual Networks | Load Balancers |
|-------------|------------------|----------------|
| ![Visão geral de network](assets/images/network-overview.png) | ![Virtual Networks](assets/images/network-vnet.png) | ![Load Balancers](assets/images/network-lbs.png) |

| Topologia: redes | Topologia: balanceadores |
|------------------|--------------------------|
| ![Topologia das redes](assets/images/network-topology.png) | ![Topologia dos balanceadores](assets/images/network-topology-lbs.png) |

### Observability

| Visão geral | Diagnostic Settings |
|-------------|---------------------|
| ![Visão geral de observability](assets/images/observability-overview.png) | ![Diagnostic Settings](assets/images/observability-diagSettings.png) |

| AMA & Data Collection | Inventário |
|-----------------------|------------|
| ![AMA e Data Collection](assets/images/observability-ama-dcr.png) | ![Inventário de observabilidade](assets/images/observability-inventory.png) |

### Policy & Security

| Visão geral de Policy | Exemptions | Remediation |
|-----------------------|------------|-------------|
| ![Visão geral de Policy](assets/images/policy-overview.png) | ![Policy exemptions](assets/images/policy-exemption.png) | ![Policy remediation](assets/images/policy-remediation.png) |

| Conformidade de tags |
|----------------------|
| ![Conformidade de tags](assets/images/policy-tags.png) |

| Visão geral de Security | Security Recommendations |
|-------------------------|--------------------------|
| ![Visão geral de Security](assets/images/security-overview.png) | ![Security recommendations](assets/images/security-recommendation.png) |

### Findings

| General | Cost | Observability |
|---------|------|---------------|
| ![Findings gerais](assets/images/findings-general.png) | ![Findings de custo](assets/images/findings-cost.png) | ![Findings de observabilidade](assets/images/findings-observability.png) |

---

## ✅ Requisitos

- **PowerShell 7.1+** (`pwsh`)
- **Módulos Az**: `Az.Accounts`, `Az.ResourceGraph`
- Uma **sessão no Azure**. Sem ela, ou quando ela expirou, o AER abre o login com código de dispositivo
- **RBAC no escopo alvo**:
  - `Reader` — mínimo, para o inventário e a maioria das páginas
  - `Monitoring Reader` — recomendado, para dados de observabilidade mais ricos
  - `Cost Management Reader` — para o custo e a economia. *Reader* também funciona na maioria dos contratos, quando o dono da cobrança permite que os usuários vejam os valores. Sem acesso, as páginas avisam que o custo não foi lido
  - Para ler app settings de App Services (cobertura de App Insights) é necessário `Microsoft.Web/sites/config/list/Action` ; com *Reader* simples esse sinal é ignorado sem erro. App settings podem conter segredos: o AER só procura os nomes do Application Insights e não grava nenhuma configuração no relatório ([detalhes](https://kutia.io/azure-estate-report/pt/guide.html#permissions)).

## 📦 Instalação

```powershell
Install-Module AER -Scope CurrentUser
```

Isso instala o módulo da [PowerShell Gallery](https://www.powershellgallery.com/packages/AER), junto com `Az.Accounts` e `Az.ResourceGraph`. Para rodar a partir do código-fonte, veja [Setup de desenvolvimento](#setup-de-desenvolvimento).

Para atualizar, use:

```powershell
Update-AerModule
```

Ele instala a versão mais nova e remove as anteriores. O `Update-Module` mantém todas, porque o PowerShell instala cada versão ao lado das outras. O `Update-AerModule` existe a partir da versão 0.2.1. Na primeira vez, rode `Update-Module AER`, abra uma janela nova e rode `Update-AerModule`.

## 🚀 Começo rápido

```powershell
# Gere o relatório para todas as subscriptions acessíveis.
# Se você não estiver logado no Azure, a página de login abre e o código para digitar aparece aqui.
Invoke-AerReport -OpenReport
```

O relatório é gravado em `.\aer-report\index.html` (mude com `-OutputPath`). O `-OpenReport` abre no navegador padrão ao terminar.

Os exports também ficam na mesma pasta: `.\aer-report\exports\aer-report.xlsx` e `.\aer-report\exports\aer-report.pdf`.

Para validar o layout sem acesso ao Azure, use a base de exemplo embutida:

```powershell
Invoke-AerReport -SampleData -OutputPath .\aer-sample -OpenReport
```

```
  AER · Azure Estate Report v0.3.0
  ──────────────────────────────────────────────
  ▶ Resolving Azure context…
  ✓ Signed in as voce@contoso.com  tenant: contoso.onmicrosoft.com
  ✓ 21 subscription(s) in scope
  ▶ Collecting estate data…  24 collectors · parallelism 4
  ✓ Collected all 22 data sets
  ▶ Rendering HTML report…
  ✓ Report generated  C:\...\aer-report\index.html
  ✓ Excel export      C:\...\aer-report\exports\aer-report.xlsx
  ✓ PDF export        C:\...\aer-report\exports\aer-report.pdf

  Summary
  ──────────────────────────────────────
    Subscriptions                    21
    Resource groups                 312
    Resources                     4,096
    ...
  ✓ Done.
```

## 🛠️ Uso

```powershell
# Todas as subscriptions do contexto atual
Invoke-AerReport

# Pasta de saída customizada + abrir ao terminar
Invoke-AerReport -OutputPath C:\Relatorios\Contoso -OpenReport

# Apenas subscriptions específicas
Invoke-AerReport -SubscriptionId '00000000-0000-0000-0000-000000000000','1111...'

# Excluir subscriptions por nome, com mais paralelismo
Invoke-AerReport -ExcludeSubscriptionName 'Sandbox','Lab' -MaxParallelCollectors 8

# Mostrar o que mudou desde um relatório anterior
Invoke-AerReport -OutputPath .\relatorio-junho -CompareWith .\relatorio-maio

# Conferir as tags com as suas regras
Invoke-AerReport -TagRules .\tag-rules.json

# Relatório em português, com o custo em dólares
Invoke-AerReport -Language pt-BR -Currency USD

# Relatório sem nomes, IDs e endereços reais
Invoke-AerReport -OutputPath .\relatorio-sem-nomes -Anonymize

# Azure Government (AzureChinaCloud para o Azure na China)
Connect-AzAccount -Environment AzureUSGovernment
Invoke-AerReport

# Gerar um relatório de demo/layout com dados fake embutidos
Invoke-AerReport -SampleData -OutputPath .\aer-sample -OpenReport

# Capturar um objeto de sumário para automação
$r = Invoke-AerReport -PassThru
$r.Resources; $r.Score; $r.MonthlyCost; $r.MonthlySavings; $r.IndexHtml; $r.ExcelWorkbook; $r.PdfReport
```

### Parâmetros

| Parâmetro | Tipo | Padrão | Descrição |
|-----------|------|--------|-----------|
| `-OutputPath` | string | `.\aer-report` | Pasta do relatório HTML (criada se não existir). Entrada: `index.html`. |
| `-SubscriptionId` | string[] | *(todas)* | Um ou mais IDs de subscription a incluir. |
| `-ExcludeSubscriptionName` | string[] | *(nenhuma)* | Exclui as subscriptions que têm este texto em qualquer parte do nome (sem distinção de maiúsculas). |
| `-ManagementGroup` | string | *(nenhum)* | Nome ou ID de um management group. O relatório tem só as assinaturas abaixo dele, em qualquer nível. |
| `-MaxParallelCollectors` | int (1–10) | `4` | Quantos coletores rodam em paralelo. |
| `-CompareWith` | string | *(nenhuma)* | Pasta de um relatório anterior. A página Changes mostra o que foi adicionado, removido ou alterado desde então, e a nota guarda o histórico. |
| `-TagRules` | string | *(nenhum)* | Arquivo JSON com as tags que todo recurso precisa ter. Veja [Regras de tags](#regras-de-tags). |
| `-Currency` | `Billing`, `USD` | `Billing` | Moeda do custo. Com assinaturas cobradas em mais de uma moeda, o relatório usa dólares. |
| `-Language` | `en`, `pt-BR` | `en` | Idioma das páginas, da planilha e do PDF. O texto que o Azure escreve, como as recomendações do Advisor, continua em inglês. |
| `-Anonymize` | switch | off | Troca nomes, IDs e endereços por rótulos como `resource-12`. [Confira o resultado](https://kutia.io/azure-estate-report/pt/guide.html#share) antes de compartilhar. |
| `-SampleData` | switch | off | Gera um relatório rico com dados fake sem conectar no Azure. Útil para screenshots, demos e validação de layout. |
| `-OpenReport` | switch | off | Abre o relatório no navegador ao terminar. |
| `-PassThru` | switch | off | Retorna um objeto de sumário (caminhos, contagens, duração). |

### Regras de tags

Escreva as regras em um arquivo JSON, como o [examples/tag-rules.json](examples/tag-rules.json), e informe o caminho com `-TagRules`:

```json
{
  "required": [
    { "name": "owner" },
    { "name": "environment", "allowed": ["prod", "test", "dev"] },
    { "name": "costCenter", "pattern": "^cc-[0-9]{4}$" }
  ],
  "excludeTypes": ["microsoft.network/networkwatchers"]
}
```

- `allowed` é a lista de valores aceitos e `pattern` é uma expressão regular. Uma regra só com o nome aceita qualquer valor.
- O Azure ignora maiúsculas e minúsculas no nome da tag, e o AER também. Já o valor precisa ser igual.
- `excludeTypes` deixa tipos de recurso de fora. Aceita `*`, como `microsoft.insights/*`.

### Como a nota é calculada

Cada pilar é a média dos sinais que o relatório conseguiu ler, de 0 a 100, e a nota geral é a média dos pilares. Os sinais são a pontuação do Azure Advisor, as avaliações do Defender for Cloud, as verificações da página General, o custo sem desperdício, as configurações de diagnóstico, o Azure Monitor Agent, a conformidade de políticas e as suas regras de tags. A página da nota lista cada um com o seu valor. Ela serve para acompanhar a evolução e não é a avaliação oficial da Microsoft.

Para ver a evolução, compare cada relatório com o anterior: `Invoke-AerReport -OutputPath .\relatorio-junho -CompareWith .\relatorio-maio`.

Ajuda completa no console:

```powershell
Get-Help Invoke-AerReport -Full
Get-Help Invoke-AerReport -Examples
```

---

## 🔒 Segurança & privacidade

- **Somente leitura por design.** O AER só faz chamadas de leitura/listagem/consulta (Resource Graph + ARM GET / `POST …/summarize|queryResults|list`). Nenhuma operação de escrita.
- **Seus dados ficam com você.** A coleta acontece localmente com as suas credenciais; o HTML embute os dados em `assets/data.js`. Nada é enviado para lugar nenhum.
- **Offline.** O relatório gerado não tem dependências externas e funciona sob `file://`.
- ⚠️ O relatório contém metadados do ambiente (nomes de recursos, IDs, configuração). Trate a pasta de saída como qualquer inventário de infraestrutura.

## 🧱 Arquitetura

```
AER.psd1 / AER.psm1          Manifest + loader do módulo (faz dot-source de tudo)
Public/Invoke-AERReport.ps1  Orquestrador (contexto → coleta paralela → render)
Core/ResourceGraph.ps1       Helper de query ARG, expansor de linhas columnar-safe, batch ARM, agregadores
Core/Compare.ps1             O que mudou entre dois relatórios
Core/Savings.ps1             O custo de cada recurso dos achados de custo
Core/Score.ps1               A nota de cada pilar
Core/ServiceCatalog.ps1      Os serviços e as propriedades que o relatório lê
Core/Topology.ps1            Redes, gateways e conexões para os diagramas
Core/Tags.ps1                As regras de tags e quem segue
Core/Remediation.ps1         O comando que corrige cada achado
Core/Anonymize.ps1           Rótulos no lugar de nomes, IDs e endereços
Collectors/*.ps1             Uma função Get-Aer* por domínio → retorna um objeto simples
Renderer/
  Dashboard.ps1              Registro de páginas, menu lateral, scaffolds HTML por página, shell do documento
  Export.ps1                 Geração offline de XLSX/PDF e helpers OpenXML/PDF nativos
  Assets/Script.ps1          O app vanilla-JS (IIFE única) — tabelas, gráficos, diagramas
  Assets/Icons.ps1           Os ícones (Lucide)
  Assets/ScriptDetails.ps1   O painel lateral e as páginas de serviços e operações
  Assets/ScriptTopology.ps1  Os diagramas da página Topologia
  Assets/Style.ps1           A folha de estilos, com os temas claro e escuro
  Assets/Strings.ps1         Os textos em português
examples/tag-rules.json      Um exemplo para o -TagRules
```

O fluxo: os **coletores** consultam o Azure e retornam objetos PowerShell → o orquestrador serializa em `window.AerData` → o **renderer** emite um HTML por página mais os `assets/` compartilhados (style.css, app.js, data.js, services.js) → o exportador cria `exports/aer-report.xlsx` e `exports/aer-report.pdf`. O JS lê o `AerData` e monta a UI no cliente.

---

## 🤝 Como contribuir

Contribuições são muito bem-vindas — novos coletores, páginas, checagens, correções e docs. O [CONTRIBUTING.md](CONTRIBUTING.md) (em inglês) tem as regras, os testes e como publicar uma versão. Para relatar uma vulnerabilidade, siga o [SECURITY.md](SECURITY.md).

### Setup de desenvolvimento

```powershell
git clone https://github.com/KutiaIO/azure-estate-report.git
cd azure-estate-report
Install-Module Az.Accounts, Az.ResourceGraph -Scope CurrentUser
Connect-AzAccount
Import-Module ./AER.psd1 -Force
Invoke-AerReport -OutputPath ./output-test   # ./output-test está no .gitignore
```

> 💡 O PowerShell faz cache dos módulos importados. Após editar qualquer `.ps1`, rode `Import-Module ./AER.psd1 -Force` (ou abra um terminal novo) antes de regenerar.

### Fluxo de branches & PR

1. Crie a branch a partir de `main` (ex.: `feature-xxxx` / `fix-...`).
2. Faça commits objetivos.
3. Abra um Pull Request para `main`. Mantenha o PR focado em uma feature/correção.
4. Descreva o que mudou e como você validou.

### Adicionando uma nova seção de domínio (o padrão)

1. **Coletor** — crie `Collectors/MinhaCoisa.ps1` com `Get-AerMinhaCoisa` retornando um `[pscustomobject]`.
2. **Conecte** em `Public/Invoke-AERReport.ps1` (quatro pontos): o array `$collectors`, o switch `$collectorFile`, o switch `$data` e a chave em `$reportData`.
3. **Página** — em `Renderer/Dashboard.ps1`: adicione uma entrada em `$script:AerPages`, um `navItem` no menu e um scaffold HTML em `Get-AerPageContent`.
4. **Render** — em `Renderer/Assets/Script.ps1`: leia `d.minhaCoisa` e monte a UI (reaproveite `initDataTable`, `renderDonut`, `renderBars`, `setHeader`, `kvGrid` e os helpers de pills).
5. **Idioma** — coloque o texto para pessoas dentro de `T('...')`, em inglês, e adicione a linha dele em `Renderer/Assets/Strings.ps1`. Um teste encontra os textos sem tradução.

### Convenções & armadilhas (aprendidas na prática)

- **Alvo PowerShell 7**; use apenas chamadas Azure de leitura.
- **Quirk columnar do ARG:** o `Search-AzGraph` pode, de forma intermitente, retornar um objeto *columnar* em vez de um objeto por linha. Para queries `project` só com colunas escalares, envolva o resultado com `Expand-AerRows` (em `Core/ResourceGraph.ps1`). Não use em queries que legitimamente retornam colunas com array.
- **Recursos em escopo de Management Group** (ex.: Policy assignments/exemptions) são **descartados** por uma query escopada em subscription — consulte o endpoint REST do ARG **sem** filtro de `subscriptions` (e `resultFormat=objectArray`) quando precisar do escopo de MG.
- **Palavras reservadas do KQL:** não use `kind` como coluna de saída do `project` (faça alias, ex.: `dcrKind = tostring(kind)`).
- **Variáveis automáticas do PowerShell:** nunca reutilize `$pid` ou `$host` como variáveis próprias (são read-only).
- **Arrays em JSON:** o `ConvertTo-Json` desempacota arrays de um elemento — o lado JS normaliza listas com `toArr()`; o `ConvertFrom-Json` do PS7 converte datas ISO automaticamente para `[datetime]` (formate com cuidado).
- **Batch ARM:** use `Invoke-AerArmBatch` (≤20 requisições por chamada) para REST por recurso (ex.: diagnostic settings).
- **Valide antes de commitar:**
  ```powershell
  [System.Management.Automation.Language.Parser]::ParseFile('caminho\arquivo.ps1',[ref]$null,[ref]([ref]$errs).Value)
  Import-Module ./AER.psd1 -Force; Invoke-AerReport -OutputPath ./output-test
  ```

---

## 🗺️ Roadmap

- Páginas de detalhe por categoria para seções adicionais
- Exportação opcional em CSV dos dados coletados

## 📄 Licença

MIT. Veja [LICENSE](LICENSE). Por [Kutia](https://kutia.io/). Sem afiliação com a Microsoft.

Para ir mais fundo no monitoramento, categoria por categoria de log, veja o [Azure Observability Report](https://kutia.io/azure-observability-report/pt/).
