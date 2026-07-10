/* Stark Strong — camada de acesso ao BLOG (Supabase).
   Roda no build (frontmatter Astro, contexto server), como catalog.ts.
   Só posts publicados chegam aqui (a RLS também garante isso p/ anon). */
import { supabase } from './supabase';

export interface ViewPostCategory {
  id: number;
  slug: string;
  nome: string;
  descricao: string;
  ordem: number;
  total: number; // posts publicados na categoria
}

export interface ViewPost {
  id: number;
  slug: string;
  url: string;             // caminho canônico: /blog/<categoria>/<slug> (sem categoria: /blog/<slug>)
  title: string;
  excerpt: string;
  contentHtml: string;
  img: string;
  imgAlt: string;
  category: { nome: string; slug: string } | null;
  author: string;
  tags: string[];
  metaTitle: string;       // já resolvido (meta_title || título)
  metaDescription: string; // já resolvido (meta_description || resumo)
  publishedAt: string;     // ISO
  updatedAt: string;       // ISO
  dateBR: string;          // "12 jun 2025"
  dateISO: string;         // "2025-06-12"
  readingMin: number;      // tempo de leitura estimado
  destaque: boolean;
}

const PLACEHOLDER_IMG = '/assets/photo-gym-dark.png';

function fmtBR(iso: string): string {
  return new Date(iso)
    .toLocaleDateString('pt-BR', { day: '2-digit', month: 'short', year: 'numeric' })
    .replace(/\./g, '')
    .replace(/ de /g, ' ');
}

function readingTime(html: string): number {
  const words = html.replace(/<[^>]+>/g, ' ').split(/\s+/).filter(Boolean).length;
  return Math.max(1, Math.round(words / 200));
}

type Row = {
  id: number;
  slug: string;
  titulo: string;
  resumo: string | null;
  conteudo: string | null;
  imagem_destaque: string | null;
  imagem_destaque_alt: string | null;
  autor: string;
  tags: string[] | null;
  meta_title: string | null;
  meta_description: string | null;
  destaque: boolean;
  published_at: string | null;
  updated_at: string;
  created_at: string;
  post_categorias: { nome: string; slug: string } | null;
};

function mapPost(r: Row): ViewPost {
  const publishedAt = r.published_at || r.created_at;
  const content = r.conteudo || '';
  return {
    id: r.id,
    slug: r.slug,
    url: r.post_categorias ? `/blog/${r.post_categorias.slug}/${r.slug}` : `/blog/${r.slug}`,
    title: r.titulo,
    excerpt: r.resumo || '',
    contentHtml: content,
    img: r.imagem_destaque || PLACEHOLDER_IMG,
    imgAlt: r.imagem_destaque_alt || r.titulo,
    category: r.post_categorias ? { nome: r.post_categorias.nome, slug: r.post_categorias.slug } : null,
    author: r.autor || 'Equipe Stark Strong',
    tags: r.tags || [],
    metaTitle: r.meta_title || r.titulo,
    metaDescription: r.meta_description || r.resumo || '',
    publishedAt,
    updatedAt: r.updated_at || publishedAt,
    dateBR: fmtBR(publishedAt),
    dateISO: publishedAt.slice(0, 10),
    readingMin: readingTime(content),
    destaque: !!r.destaque,
  };
}

/* ---------- cache (igual ao catalog.ts: só no build) ---------- */
const SELECT = '*, post_categorias(nome,slug)';
const CACHE = !import.meta.env.DEV;
let _posts: Promise<ViewPost[]> | null = null;
let _cats: Promise<ViewPostCategory[]> | null = null;

/** Posts publicados, mais recentes primeiro. */
export function getPosts(): Promise<ViewPost[]> {
  if (!_posts || !CACHE) {
    _posts = supabase
      .from('posts')
      .select(SELECT)
      .eq('publicado', true)
      .order('published_at', { ascending: false })
      .then(({ data, error }) => {
        if (error) {
          if (import.meta.env.DEV) console.warn('getPosts:', error.message);
          return [];
        }
        return ((data ?? []) as Row[]).map(mapPost);
      });
  }
  return _posts;
}

export async function getPost(slug: string): Promise<ViewPost | undefined> {
  return (await getPosts()).find((p) => p.slug === slug);
}

/** Categorias de posts com contagem de publicados (só as que têm post aparecem no site). */
export function getPostCategories(): Promise<ViewPostCategory[]> {
  if (!_cats || !CACHE) {
    _cats = Promise.all([
      supabase.from('post_categorias').select('id,slug,nome,descricao,ordem').order('ordem').order('nome'),
      getPosts(),
    ]).then(([{ data, error }, posts]) => {
      if (error) {
        if (import.meta.env.DEV) console.warn('getPostCategories:', error.message);
        return [];
      }
      return (data ?? []).map((c: any) => ({
        id: c.id,
        slug: c.slug,
        nome: c.nome,
        descricao: c.descricao || '',
        ordem: c.ordem,
        total: posts.filter((p) => p.category?.slug === c.slug).length,
      }));
    });
  }
  return _cats;
}

/** Destaques para o topo da home do blog (cai nos mais recentes se ninguém for marcado). */
export async function getFeaturedPosts(n = 3): Promise<ViewPost[]> {
  const all = await getPosts();
  const flagged = all.filter((p) => p.destaque).slice(0, n);
  return flagged.length ? flagged : all.slice(0, n);
}

/** Últimos posts (para a seção da home do site). */
export async function getLatestPosts(n = 3): Promise<ViewPost[]> {
  return (await getPosts()).slice(0, n);
}

/** Relacionados: mesma categoria primeiro, completa com recentes. */
export async function getRelatedPosts(post: ViewPost, n = 3): Promise<ViewPost[]> {
  const all = (await getPosts()).filter((p) => p.slug !== post.slug);
  const same = all.filter((p) => p.category && p.category.slug === post.category?.slug);
  const rest = all.filter((p) => !same.includes(p));
  return [...same, ...rest].slice(0, n);
}
