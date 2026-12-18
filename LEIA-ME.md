# Trilha — login e banco de dados (Supabase + Render)

O site continua sendo um arquivo só (`index.html`) hospedado no Render.
Quem guarda as tarefas e os logins é o Supabase (banco de dados gratuito).
Cada pessoa cria a própria conta e vê apenas as próprias tarefas,
em qualquer aparelho.

## 1. Criar o banco no Supabase (uma vez só)

1. Entre em https://supabase.com e crie uma conta (pode ser com o GitHub).
2. Clique em **New project**, dê o nome `trilha`, crie uma senha forte
   para o banco e guarde essa senha. Região: a mais perto do Brasil
   (South America, se aparecer). Aguarde o projeto ficar pronto.
3. No menu lateral, abra **SQL Editor > New query**.
4. Cole todo o conteúdo do arquivo `setup.sql` e clique em **Run**.
   Tem que aparecer sucesso, sem erro vermelho.
5. Para a conta funcionar na hora, sem e-mail de confirmação:
   **Authentication > Sign In / Providers > Email** e desligue
   **Confirm email**. Salve.
6. Pegue os dois dados de conexão:
   - **Project Settings > Data API**: copie a **Project URL**
     (algo como `https://abcdefgh.supabase.co`)
   - **Project Settings > API Keys**: copie a **Publishable key**
     (começa com `sb_publishable_`)
   - Nunca copie nem compartilhe a **Secret key** (`sb_secret_`).

## 2. Ligar o site ao banco

Envie a Project URL e a Publishable key para o Muse colar no
`index.html`, ou cole você mesmo no topo do arquivo, nas linhas
`SUPABASE_URL` e `SUPABASE_KEY`.

A Publishable key é pública por design: quem protege os dados são as
regras de segurança criadas pelo `setup.sql` (cada usuário só acessa
as próprias tarefas).

## 3. Publicar no Render

Mesmo processo de antes: `index.html` na raiz do repositório no GitHub,
Render > New + > Static Site, Build Command em branco,
Publish Directory `.`

## Observações

- Qualquer pessoa com o link pode criar uma conta, mas só enxerga as
  próprias tarefas. Para fechar os cadastros depois que a equipe tiver
  conta: **Authentication > Sign In / Providers** e desligue
  **Allow new users to sign up**.
- No plano gratuito, o Supabase pausa o projeto se ficar cerca de uma
  semana sem nenhum acesso. Se isso acontecer, é só entrar no painel
  e clicar para reativar; os dados não são apagados.
- Esqueci a senha: por enquanto a redefinição é feita pelo painel do
  Supabase, em **Authentication > Users**.

## Tarefas mensais

Na aba **Mensais** você cadastra um modelo uma vez (nome + etapas).
Todo dia 1º ele nasce sozinho na lista de tarefas como tarefa normal,
com o mês no final do nome (ex.: "Fechamento IPTU - janeiro") e as
etapas desmarcadas. Se você só abrir o Trilha depois do dia 1º, a
cópia do mês nasce na abertura, sem duplicar.

- Editar o modelo vale para os próximos meses; a cópia do mês atual
  não muda. Marcar etapas na cópia vale só para aquele mês.
- Dá para pausar (não nasce no mês que vem, sem excluir), excluir só
  a cópia de um mês (o modelo continua) ou excluir o modelo inteiro
  (apaga também as cópias e o histórico).
- Criando no meio do mês, o interruptor "Começar já neste mês"
  decide se a primeira cópia já aparece ou só no dia 1º seguinte.
- As tabelas `monthly_templates` e `monthly_occurrences` e as
  colunas mensais de `tasks` são criadas pelo mesmo `setup.sql`
  (pode rodar de novo em projeto existente, sem apagar tarefas).

## Relatório anual

No botão **Relatório**, o relatório anual pode ser emitido em
qualquer dia do ano: tarefas cumpridas, pontualidade (cumpridas em
tempo hábil), cumpridas com atraso, não cumpridas e em aberto, com
gráfico mês a mês, lista filtrável, desempenho das mensais e
download em Excel e PDF. O campo **Título do relatório** (padrão
"Setor de IPTU") entra no título, nos arquivos e no nome do
arquivo, sempre seguido de "Relatório anual de AAAA". No PDF, a
marca Trilha fica pequena e discreta no topo direito de todas as
páginas e as páginas são numeradas no rodapé.

A data de conclusão de cada tarefa fica na coluna `completed_at`
(criada pelo `setup.sql`, com recuperação do histórico a partir dos
passos marcados).
