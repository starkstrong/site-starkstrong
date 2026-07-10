-- Stark Strong — BLOG (posts + categorias de posts)
-- Leitura pública apenas de posts publicados; escrita só para autenticados.
-- Idempotente: pode rodar mais de uma vez.
-- Rodar com: node scripts/db-migrate.mjs supabase/blog.sql

-- =========================================================
-- Tabelas
-- =========================================================

create table if not exists public.post_categorias (
  id bigint generated always as identity primary key,
  nome text not null,
  slug text not null unique,
  descricao text,
  ordem int not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.posts (
  id bigint generated always as identity primary key,
  titulo text not null,
  slug text not null unique,
  resumo text,                                   -- excerpt (cards + meta description fallback)
  conteudo text,                                 -- HTML do corpo do post
  imagem_destaque text,                          -- URL da imagem destaque
  imagem_destaque_alt text,                      -- alt text (SEO/acessibilidade)
  categoria_id bigint references public.post_categorias(id) on delete set null,
  autor text not null default 'Equipe Stark Strong',
  tags text[] not null default '{}',
  meta_title text,                               -- <title> custom (SEO)
  meta_description text,                         -- meta description custom (SEO)
  publicado boolean not null default false,
  destaque boolean not null default false,       -- aparece no topo da home do blog
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists posts_categoria_idx on public.posts (categoria_id);
create index if not exists posts_publicado_idx on public.posts (publicado, published_at desc);

-- =========================================================
-- RLS
-- =========================================================

alter table public.post_categorias enable row level security;
alter table public.posts enable row level security;

-- leitura pública
drop policy if exists "leitura publica post_categorias" on public.post_categorias;
create policy "leitura publica post_categorias" on public.post_categorias
  for select using (true);

drop policy if exists "leitura publica posts publicados" on public.posts;
create policy "leitura publica posts publicados" on public.posts
  for select using (publicado = true);

-- escrita (e leitura de rascunhos) só para autenticados
drop policy if exists "admin escreve post_categorias" on public.post_categorias;
create policy "admin escreve post_categorias" on public.post_categorias
  for all to authenticated using (true) with check (true);

drop policy if exists "admin escreve posts" on public.posts;
create policy "admin escreve posts" on public.posts
  for all to authenticated using (true) with check (true);

-- =========================================================
-- Storage — bucket público para imagens do blog
-- =========================================================

insert into storage.buckets (id, name, public)
values ('blog', 'blog', true)
on conflict (id) do nothing;

drop policy if exists "leitura publica bucket blog" on storage.objects;
create policy "leitura publica bucket blog" on storage.objects
  for select using (bucket_id = 'blog');

drop policy if exists "admin escreve bucket blog" on storage.objects;
create policy "admin escreve bucket blog" on storage.objects
  for all to authenticated
  using (bucket_id = 'blog')
  with check (bucket_id = 'blog');

-- =========================================================
-- Seed — categorias
-- =========================================================

insert into public.post_categorias (nome, slug, descricao, ordem) values
  ('Guias de Compra',           'guias-de-compra', 'Como escolher equipamentos e planejar o investimento da sua academia.', 0),
  ('Tecnologia e Biomecânica',  'tecnologia',      'Engenharia, materiais e biomecânica por trás dos equipamentos profissionais.', 1),
  ('Manutenção',                'manutencao',      'Rotinas de cuidado que prolongam a vida útil do seu maquinário.', 2),
  ('Gestão de Academia',        'gestao',          'Layout, operação e estratégias para academias e espaços fitness.', 3)
on conflict (slug) do nothing;

-- =========================================================
-- Seed — posts de teste (publicados)
-- =========================================================

insert into public.posts (titulo, slug, resumo, conteudo, imagem_destaque, imagem_destaque_alt, categoria_id, tags, meta_title, meta_description, publicado, destaque, published_at)
select
  'Como escolher equipamentos para montar sua academia do zero',
  'como-escolher-equipamentos-academia',
  'Do estudo do público ao cronograma de compra: um roteiro prático para escolher os equipamentos certos e evitar os erros mais caros de quem está montando uma academia.',
  $html$
<p>Montar uma academia do zero é um investimento alto — e a maior parte dele vai para os equipamentos. Escolher errado significa dinheiro parado, manutenção cara e alunos insatisfeitos. Este guia resume o processo que recomendamos aos nossos clientes antes de fechar qualquer pedido.</p>
<h2>1. Comece pelo público, não pelo catálogo</h2>
<p>O erro mais comum é escolher máquinas pela aparência ou pelo preço. A pergunta certa é: <strong>quem vai treinar aqui?</strong> Uma academia voltada a hipertrofia precisa de baterias de peso mais robustas e mais estações de membros superiores. Um estúdio funcional prioriza racks, acessórios e área livre.</p>
<ul>
  <li><strong>Público iniciante:</strong> máquinas guiadas com ajustes simples e pictogramas claros.</li>
  <li><strong>Público avançado:</strong> pesos livres, racks e máquinas convergentes com carga alta.</li>
  <li><strong>Reabilitação e terceira idade:</strong> equipamentos com carga inicial baixa e incrementos pequenos.</li>
</ul>
<h2>2. Dimensione pela hora de pico</h2>
<p>Calcule quantos alunos treinam simultaneamente no horário mais cheio (em geral, 18h às 21h). A regra prática do setor: <strong>1 estação de treino para cada 2 a 3 alunos no pico</strong>. Menos que isso gera fila; mais que isso é capital imobilizado.</p>
<h2>3. Estrutura importa mais do que estofado</h2>
<p>Estofado se troca; estrutura, não. Avalie a espessura do tubo de aço, o tratamento anticorrosão da pintura e o tipo de rolamento das articulações. Equipamentos profissionais usam aço carbono de parede grossa e solda robotizada — é isso que separa uma máquina que dura 15 anos de uma que folga em 3.</p>
<blockquote>Peça sempre a ficha técnica com a espessura do aço e a carga máxima testada. Fabricante sério tem esse dado na ponta da língua.</blockquote>
<h2>4. Garantia e assistência valem dinheiro</h2>
<p>Verifique o prazo de garantia da estrutura (o mercado profissional trabalha com 5 anos), a disponibilidade de peças de reposição e se o fabricante presta assistência na sua região. Uma máquina parada por falta de peça é prejuízo direto na retenção de alunos.</p>
<h2>5. Feche um cronograma de entrega e montagem</h2>
<p>Equipamento profissional não é item de prateleira. Alinhe o prazo de fabricação com a obra do espaço e confirme se a montagem está inclusa. Na Stark Strong, a instalação é feita por equipe própria — e entra no cronograma do orçamento.</p>
<h2>Checklist final antes de fechar o pedido</h2>
<ul>
  <li>Lista de equipamentos validada com o perfil dos alunos;</li>
  <li>Quantidade dimensionada pela hora de pico;</li>
  <li>Ficha técnica com espessura de aço e carga testada;</li>
  <li>Garantia de estrutura de 5 anos por escrito;</li>
  <li>Prazo de entrega e montagem no contrato.</li>
</ul>
<p>Quer ajuda para dimensionar sua lista? <a href="/orcamento">Monte um orçamento sem compromisso</a> — nossa equipe responde com proposta e prazo em até 1 dia útil.</p>
$html$,
  '/assets/photo-gym-dark.png',
  'Academia profissional equipada com máquinas Stark Strong',
  (select id from public.post_categorias where slug = 'guias-de-compra'),
  array['montar academia','equipamentos de musculação','guia de compra','investimento'],
  'Como escolher equipamentos para academia: guia completo',
  'Roteiro prático para escolher equipamentos de musculação: público, dimensionamento por hora de pico, estrutura, garantia e cronograma. Evite os erros mais caros.',
  true, true, now() - interval '2 days'
where not exists (select 1 from public.posts where slug = 'como-escolher-equipamentos-academia');

insert into public.posts (titulo, slug, resumo, conteudo, imagem_destaque, imagem_destaque_alt, categoria_id, tags, meta_title, meta_description, publicado, destaque, published_at)
select
  'Biomecânica: por que o ângulo de trabalho importa mais do que a carga',
  'biomecanica-angulo-de-trabalho',
  'Entenda como o ângulo de trabalho de uma máquina define o estímulo muscular real — e por que duas máquinas com o mesmo peso podem gerar resultados completamente diferentes.',
  $html$
<p>Dois equipamentos podem ter a mesma bateria de 100 kg e entregar estímulos completamente diferentes. A diferença está na <strong>biomecânica</strong>: o caminho que a carga percorre e o ângulo em que ela resiste ao movimento.</p>
<h2>O que é o ângulo de trabalho</h2>
<p>É o ângulo entre a linha de ação da resistência e o segmento corporal que se move. Ele determina em que ponto da amplitude o músculo recebe mais tensão. Uma máquina bem projetada posiciona o pico de resistência onde o músculo é mais forte — e alivia onde a articulação é mais vulnerável.</p>
<h2>Curva de resistência: o segredo das máquinas profissionais</h2>
<p>Máquinas com came (polia excêntrica) ajustam a resistência ao longo do movimento para acompanhar a curva de força natural do músculo. É por isso que um voador profissional "pesa" diferente de um caseiro com a mesma carga nominal:</p>
<ul>
  <li><strong>Início do movimento:</strong> resistência menor, protegendo a articulação alongada;</li>
  <li><strong>Meio da amplitude:</strong> pico de tensão, onde o músculo tem mais capacidade de força;</li>
  <li><strong>Final do movimento:</strong> resistência sustentada para manter o estímulo na contração.</li>
</ul>
<h2>Convergência e trajetória natural</h2>
<p>Nos movimentos de empurrar e puxar, os braços não se movem em linha reta — eles convergem. Máquinas convergentes reproduzem esse arco natural, permitindo recrutamento muscular mais completo e menos estresse nos ombros e cotovelos.</p>
<blockquote>Regra prática: sente na máquina e execute o movimento sem carga. Se a trajetória parecer "brigar" com seu corpo, a biomecânica está errada — não importa o peso da bateria.</blockquote>
<h2>O que avaliar na prática</h2>
<ul>
  <li>Ajustes de banco e apoio que alinham a articulação ao eixo da máquina;</li>
  <li>Movimento fluido, sem pontos de "trava" ou solavanco;</li>
  <li>Incrementos de carga pequenos o suficiente para progressão gradual;</li>
  <li>Pico de resistência no meio da amplitude, não no início.</li>
</ul>
<p>Toda a linha Stark Strong é projetada com estudo de curva de resistência e trajetória convergente. <a href="/produtos">Conheça os equipamentos</a> e sinta a diferença na primeira repetição.</p>
$html$,
  '/assets/photo-machine-hero.png',
  'Máquina de musculação profissional Stark Strong em destaque',
  (select id from public.post_categorias where slug = 'tecnologia'),
  array['biomecânica','curva de resistência','máquinas convergentes','engenharia'],
  'Biomecânica de máquinas: por que o ângulo importa mais que a carga',
  'Como o ângulo de trabalho e a curva de resistência definem o estímulo muscular real. Saiba o que avaliar na biomecânica de um equipamento profissional.',
  true, true, now() - interval '9 days'
where not exists (select 1 from public.posts where slug = 'biomecanica-angulo-de-trabalho');

insert into public.posts (titulo, slug, resumo, conteudo, imagem_destaque, imagem_destaque_alt, categoria_id, tags, meta_title, meta_description, publicado, destaque, published_at)
select
  'Manutenção preventiva: a rotina que dobra a vida útil dos seus equipamentos',
  'manutencao-preventiva-equipamentos',
  'Um plano de manutenção simples — diário, semanal e mensal — que evita 90% das quebras e mantém o maquinário da sua academia funcionando como novo por muito mais tempo.',
  $html$
<p>Equipamento profissional é feito para durar décadas — mas só com manutenção. A boa notícia: a rotina que evita a grande maioria das quebras cabe em poucos minutos por dia. Este é o plano que recomendamos para todas as academias que atendemos.</p>
<h2>Rotina diária (5 minutos por área)</h2>
<ul>
  <li><strong>Limpeza dos estofados</strong> com pano úmido e sabão neutro — suor é corrosivo para costuras e espumas;</li>
  <li><strong>Inspeção visual de cabos e polias:</strong> qualquer fio desencapado tira a máquina de uso imediatamente;</li>
  <li>Conferir se pinos de carga e presilhas estão nos lugares.</li>
</ul>
<h2>Rotina semanal</h2>
<ul>
  <li><strong>Lubrificação das colunas guia</strong> das baterias de peso com lubrificante de silicone (nunca graxa comum, que acumula poeira);</li>
  <li>Aperto de parafusos aparentes de bancos, pegadas e apoios;</li>
  <li>Teste de movimento em vazio: ruído novo é sempre sintoma, nunca ruído "normal".</li>
</ul>
<h2>Rotina mensal</h2>
<ul>
  <li>Inspeção completa de cabos de aço: trocar ao primeiro sinal de desgaste — o custo do cabo é irrisório perto de um acidente;</li>
  <li>Verificação de rolamentos e buchas das articulações;</li>
  <li>Revisão da pintura: pontos de ferrugem tratados cedo não evoluem.</li>
</ul>
<h2>O que nunca fazer</h2>
<blockquote>Não use produtos com cloro ou álcool concentrado nos estofados, não lubrifique com óleo automotivo e não "adapte" peças de reposição. Cada um desses atalhos encurta a vida do equipamento em anos.</blockquote>
<h2>Quando chamar a assistência técnica</h2>
<p>Ruídos internos na bateria de peso, folga em articulação estrutural e qualquer trinca de solda são casos para técnico especializado. A Stark Strong mantém suporte técnico próprio e peças de reposição para toda a linha — <a href="/central-de-ajuda">fale com a nossa equipe</a>.</p>
<p>Com essa rotina, o maquinário passa dos 15 anos de uso intenso mantendo a experiência de treino que fideliza aluno.</p>
$html$,
  '/assets/photo-detail-plate.png',
  'Detalhe da bateria de peso de um equipamento Stark Strong',
  (select id from public.post_categorias where slug = 'manutencao'),
  array['manutenção','vida útil','equipamentos','academia'],
  'Manutenção preventiva de equipamentos de academia: rotina completa',
  'Plano de manutenção diário, semanal e mensal que evita 90% das quebras. Aprenda a rotina que dobra a vida útil dos equipamentos da sua academia.',
  true, false, now() - interval '16 days'
where not exists (select 1 from public.posts where slug = 'manutencao-preventiva-equipamentos');

insert into public.posts (titulo, slug, resumo, conteudo, imagem_destaque, imagem_destaque_alt, categoria_id, tags, meta_title, meta_description, publicado, destaque, published_at)
select
  'Quanto custa montar uma academia de condomínio? Guia de planejamento',
  'academia-de-condominio-guia',
  'Espaço, lista de equipamentos essenciais e faixas de investimento: o que o síndico precisa saber antes de aprovar a academia do condomínio em assembleia.',
  $html$
<p>A academia é hoje um dos itens de lazer mais valorizados em condomínios — valoriza o imóvel e é usada o ano inteiro. Mas o projeto precisa nascer certo: espaço subdimensionado ou equipamento doméstico em uso coletivo viram dor de cabeça rápido.</p>
<h2>O espaço mínimo que funciona</h2>
<p>Para um condomínio de porte médio, o ponto de partida saudável é <strong>40 a 60 m²</strong>, com pé-direito de pelo menos 2,6 m, ventilação e piso emborrachado. Abaixo disso, priorize menos estações com mais qualidade — nunca o contrário.</p>
<h2>A lista essencial de equipamentos</h2>
<p>Uma configuração equilibrada para uso coletivo:</p>
<ul>
  <li><strong>Cardio:</strong> 2 esteiras profissionais e 1 bicicleta ergométrica;</li>
  <li><strong>Musculação guiada:</strong> 4 a 6 máquinas cobrindo os grandes grupos (pernas, costas, peito, ombros);</li>
  <li><strong>Peso livre:</strong> 1 par de halteres de 2 a 20 kg com suporte, 2 bancos ajustáveis;</li>
  <li><strong>Acessórios:</strong> colchonetes, elásticos e espaço livre para alongamento.</li>
</ul>
<h2>Por que equipamento residencial não serve</h2>
<p>Uso coletivo é uso intenso: dezenas de ciclos por dia, usuários de todos os pesos, zero cuidado individual. Equipamento doméstico não é dimensionado para isso — a economia inicial vira manutenção constante e risco de acidente (e responsabilidade civil do condomínio).</p>
<blockquote>Equipamento profissional em condomínio não é luxo: é a diferença entre um investimento que dura 15 anos e um problema recorrente de assembleia.</blockquote>
<h2>Faixas de investimento</h2>
<p>O valor varia com a configuração, mas o raciocínio de planejamento é simples: rateado entre as unidades e diluído no tempo de vida útil do maquinário profissional, o custo mensal por condômino costuma ser menor que uma diária de day-use em academia comercial.</p>
<h2>Como conduzir o projeto</h2>
<ul>
  <li>Levante o espaço disponível e tire fotos e medidas;</li>
  <li>Peça um projeto de layout com os equipamentos em escala;</li>
  <li>Leve à assembleia um orçamento formal com garantia e instalação inclusas;</li>
  <li>Exija cronograma de entrega e montagem por equipe do fabricante.</li>
</ul>
<p>A Stark Strong monta o projeto completo para condomínios — layout, equipamentos e instalação. <a href="/orcamento">Solicite um orçamento</a> com as medidas do seu espaço.</p>
$html$,
  '/assets/photo-machine-rack.png',
  'Rack profissional Stark Strong em academia de condomínio',
  (select id from public.post_categorias where slug = 'guias-de-compra'),
  array['academia de condomínio','síndico','investimento','planejamento'],
  'Academia de condomínio: guia de espaço, equipamentos e custo',
  'O que o síndico precisa saber: espaço mínimo, lista de equipamentos essenciais e como planejar o investimento da academia do condomínio.',
  true, false, now() - interval '23 days'
where not exists (select 1 from public.posts where slug = 'academia-de-condominio-guia');

insert into public.posts (titulo, slug, resumo, conteudo, imagem_destaque, imagem_destaque_alt, categoria_id, tags, meta_title, meta_description, publicado, destaque, published_at)
select
  'Aço carbono, solda e pintura: o que define a estrutura de um equipamento profissional',
  'estrutura-aco-equipamento-profissional',
  'Espessura de parede, solda robotizada e pintura eletrostática: os três pilares invisíveis que separam um equipamento que dura 15 anos de um que folga em 3.',
  $html$
<p>Quando você olha duas máquinas parecidas com preços muito diferentes, a resposta quase nunca está no estofado ou no design — está no que você não vê: a estrutura. Três fatores definem quanto tempo um equipamento aguenta uso intenso.</p>
<h2>1. O aço: espessura de parede e perfil do tubo</h2>
<p>Equipamentos profissionais usam tubos de <strong>aço carbono com parede de 2 a 3 mm</strong> e perfis retangulares de seção generosa. Isso garante rigidez sob carga e resistência à fadiga — o metal flexiona milhões de vezes ao longo da vida útil sem trincar.</p>
<p>Equipamento de linha doméstica economiza exatamente aqui: parede fina dobra o custo de manutenção e limita a carga máxima com segurança.</p>
<h2>2. A solda: robotizada e contínua</h2>
<p>A solda é o ponto mais crítico de qualquer estrutura metálica. Solda robotizada garante penetração uniforme e cordão contínuo em todas as juntas — sem os poros e falhas típicos da solda manual apressada.</p>
<blockquote>Na inspeção, olhe as juntas: cordão uniforme, sem respingos e sem retrabalho aparente é sinal de processo industrial sério.</blockquote>
<h2>3. A pintura: eletrostática a pó com pré-tratamento</h2>
<p>Academia é ambiente agressivo: suor, umidade e atrito constante. A pintura eletrostática a pó, aplicada após banho de pré-tratamento antiferrugem e curada em estufa, cria uma película que resiste a anos de uso — muito além de qualquer pintura líquida convencional.</p>
<h2>Rolamentos e articulações</h2>
<p>Além dos três pilares, as articulações merecem atenção: rolamentos blindados dispensam manutenção constante e mantêm o movimento fluido. Buchas de nylon simples, comuns em linhas econômicas, desenvolvem folga com o uso e comprometem a biomecânica.</p>
<h2>Como comparar na prática</h2>
<ul>
  <li>Peça a ficha técnica com espessura de parede do tubo principal;</li>
  <li>Pergunte qual a carga máxima testada e o fator de segurança;</li>
  <li>Verifique o tipo de pintura e o pré-tratamento;</li>
  <li>Confirme a garantia estrutural — 5 anos é a referência profissional.</li>
</ul>
<p>Toda a linha Stark Strong é fabricada com aço carbono de parede reforçada, solda robotizada e pintura eletrostática — com <strong>garantia de 5 anos na estrutura</strong>. <a href="/produtos">Veja os equipamentos</a>.</p>
$html$,
  '/assets/photo-detail-plate.png',
  'Detalhe estrutural em aço de equipamento Stark Strong',
  (select id from public.post_categorias where slug = 'tecnologia'),
  array['aço carbono','estrutura','fabricação','qualidade'],
  'Estrutura de equipamento profissional: aço, solda e pintura',
  'Espessura do aço, solda robotizada e pintura eletrostática: entenda o que define a durabilidade de um equipamento de musculação profissional.',
  true, false, now() - interval '31 days'
where not exists (select 1 from public.posts where slug = 'estrutura-aco-equipamento-profissional');

insert into public.posts (titulo, slug, resumo, conteudo, imagem_destaque, imagem_destaque_alt, categoria_id, tags, meta_title, meta_description, publicado, destaque, published_at)
select
  'Layout de academia: como distribuir os equipamentos por zonas de treino',
  'layout-academia-zonas-de-treino',
  'Fluxo de circulação, zonas de treino e espaçamento seguro: os princípios de layout que melhoram a experiência do aluno e aumentam a capacidade real do seu espaço.',
  $html$
<p>O mesmo espaço, com os mesmos equipamentos, pode atender 30% mais alunos — ou 30% menos — dependendo do layout. Distribuir máquinas não é preencher planta: é desenhar o fluxo de treino.</p>
<h2>Pense em zonas, não em fileiras</h2>
<p>A organização que funciona agrupa os equipamentos pela lógica do treino:</p>
<ul>
  <li><strong>Zona de cardio:</strong> esteiras e bikes perto da entrada e das janelas — é o cartão de visita e o aquecimento;</li>
  <li><strong>Zona de musculação guiada:</strong> máquinas agrupadas por grupo muscular, no coração do salão;</li>
  <li><strong>Zona de peso livre:</strong> halteres, racks e bancos juntos, com espelho e piso reforçado;</li>
  <li><strong>Zona funcional/alongamento:</strong> área livre no fundo, longe do fluxo de passagem.</li>
</ul>
<h2>Circulação: o corredor invisível</h2>
<p>Reserve <strong>corredores de circulação de pelo menos 1,2 m</strong> entre zonas e nunca posicione um equipamento de modo que o aluno em execução invada a passagem. Fluxo cruzado na zona de peso livre é a principal causa de incidentes em academia cheia.</p>
<h2>Espaçamento entre equipamentos</h2>
<ul>
  <li>Máquinas guiadas: 60 a 80 cm entre estações;</li>
  <li>Esteiras: 30 cm nas laterais e 1 m livre atrás (segurança);</li>
  <li>Área de halteres: 1,5 m livres à frente do suporte para execução.</li>
</ul>
<blockquote>Antes de comprar, peça o projeto de layout em escala com as dimensões reais de cada equipamento. É a única forma de saber o que de fato cabe — sem surpresa no dia da montagem.</blockquote>
<h2>Erros comuns que custam caro</h2>
<ul>
  <li>Encostar máquinas na parede sem espaço de manutenção;</li>
  <li>Misturar zona funcional com passagem de circulação;</li>
  <li>Ignorar a posição de pilares e pontos elétricos no projeto;</li>
  <li>Comprar primeiro e planejar o layout depois.</li>
</ul>
<p>A Stark Strong entrega o projeto de layout junto com o orçamento dos equipamentos — sua planta com o maquinário em escala real. <a href="/orcamento">Envie as medidas do seu espaço</a> e receba a proposta completa.</p>
$html$,
  '/assets/photo-gym-dark.png',
  'Salão de academia com layout planejado por zonas de treino',
  (select id from public.post_categorias where slug = 'gestao'),
  array['layout de academia','planejamento','zonas de treino','gestão'],
  'Layout de academia: zonas de treino e espaçamento correto',
  'Como distribuir equipamentos por zonas de treino, dimensionar corredores e evitar erros de layout que reduzem a capacidade da sua academia.',
  true, false, now() - interval '40 days'
where not exists (select 1 from public.posts where slug = 'layout-academia-zonas-de-treino');
