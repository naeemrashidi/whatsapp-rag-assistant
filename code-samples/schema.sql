-- =====================================================================
-- WhatsApp RAG Assistant - database schema (PostgreSQL / pgvector)
-- =====================================================================

create extension if not exists vector;

-- ---------------------------------------------------------------------
-- Table: document_chunks
-- Stores each text chunk of the source documents along with its
-- embedding. A single document produces many rows, one per chunk.
-- ---------------------------------------------------------------------
create table if not exists document_chunks (
    id bigint generated always as identity primary key,
    content text not null,
    metadata jsonb not null default '{}'::jsonb,
    embedding vector(768)
);

create index if not exists document_chunks_embedding_idx
    on document_chunks
    using hnsw (embedding vector_cosine_ops);

create index if not exists document_chunks_metadata_idx
    on document_chunks
    using gin (metadata);

-- ---------------------------------------------------------------------
-- Function: match_document_chunks
-- Vector similarity search used by the retrieval step to find the
-- chunks most relevant to an incoming question.
-- ---------------------------------------------------------------------
create or replace function match_document_chunks (
    query_embedding vector(768),
    match_count int default 5,
    filter jsonb default '{}'
)
returns table (
    id bigint,
    content text,
    metadata jsonb,
    similarity float
)
language plpgsql
as $$
begin
    return query
    select
        document_chunks.id,
        document_chunks.content,
        document_chunks.metadata,
        1 - (document_chunks.embedding <=> query_embedding) as similarity
    from document_chunks
    where document_chunks.metadata @> filter
    order by document_chunks.embedding <=> query_embedding
    limit match_count;
end;
$$;

-- ---------------------------------------------------------------------
-- Table: bot_logs
-- Every question/answer pair is logged here for monitoring, without
-- requiring direct access to the LLM provider's dashboard.
-- ---------------------------------------------------------------------
create table if not exists bot_logs (
    id bigint generated always as identity primary key,
    created_at timestamptz not null default now(),
    requester_id text not null,
    question text not null,
    answer text,
    cited_sources text[],
    topic text,
    found_in_documents boolean,
    error text
);

create index if not exists bot_logs_created_at_idx on bot_logs (created_at desc);
create index if not exists bot_logs_topic_idx on bot_logs (topic);

-- ---------------------------------------------------------------------
-- View: top_topics
-- Quick view of the most frequently asked topics.
-- ---------------------------------------------------------------------
create or replace view top_topics as
select
    topic,
    count(*) as total_questions,
    count(*) filter (where found_in_documents = false) as unanswered,
    max(created_at) as last_asked
from bot_logs
where topic is not null
group by topic
order by total_questions desc;

-- ---------------------------------------------------------------------
-- View: recent_errors
-- Surfaces recent technical failures for quick triage.
-- ---------------------------------------------------------------------
create or replace view recent_errors as
select id, created_at, requester_id, question, error
from bot_logs
where error is not null
order by created_at desc;
