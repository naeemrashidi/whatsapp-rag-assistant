# WhatsApp RAG Assistant

A retrieval-augmented generation (RAG) assistant delivered over WhatsApp, built for a business whose field partners needed fast, accurate answers to operational questions sourced strictly from a set of official PDF documents. This repository is a generalized, anonymized reference of a production system built for a real client; identifying details have been removed to respect client confidentiality.

## Architecture

```mermaid
flowchart LR
    Partner[Partner via WhatsApp] --> Gateway[WhatsApp Business API]
    Gateway --> Orchestrator[Workflow Orchestrator]
    Orchestrator --> Embed[Embedding Model]
    Embed --> Vector[(Vector Search - PostgreSQL/pgvector)]
    Vector --> LLM[LLM - Grounded Response]
    LLM --> Orchestrator
    Orchestrator --> Gateway
    Orchestrator --> Log[(Query Log)]
```

1. A field partner sends a question over WhatsApp.
2. The workflow orchestrator receives the message via webhook and embeds the question into a vector.
3. The vector is used to search a PostgreSQL/pgvector store for the most relevant chunks of the official source documents.
4. The question and retrieved chunks are passed to an LLM with a strict grounding system prompt: answer only from the supplied context, cite sources, and return structured JSON.
5. The response is sent back to the partner over WhatsApp, and the interaction is logged for monitoring (topic breakdown, unanswered-question tracking, error triage).

## Tech Stack

| Layer | Technology |
|---|---|
| Messaging channel | WhatsApp Business API |
| Orchestration | Workflow automation platform (webhook-driven, node-based) |
| Embeddings | Text embedding model |
| Vector store | PostgreSQL + pgvector |
| LLM | Claude (Anthropic), grounded/RAG prompting |
| Monitoring | SQL views for topic frequency and error triage |

## Code Samples

- [`code-samples/schema.sql`](code-samples/schema.sql) - PostgreSQL/pgvector schema: chunk storage, similarity search function, query logging, and monitoring views.
- [`code-samples/system-prompt.md`](code-samples/system-prompt.md) - The grounding system prompt: strict context-only answers, mandatory source citation, contradiction handling, and structured JSON output for reliable downstream parsing.

## Design Notes

- The assistant is intentionally forbidden from answering outside the supplied context, to avoid giving field partners incorrect operational guidance on time-sensitive matters.
- Structured JSON output (answer, sources, topic, found) makes responses reliably parseable by the orchestration layer, rather than relying on free-text parsing.
- Every interaction is logged with a `found` flag, so unanswered questions surface a documentation gap rather than silently failing.
- New source documents can be added or updated by name; updating a document with the same name automatically supersedes the previous version's chunks.

## About This Repository

This is a generalized reference based on a real production deployment. Client name, partner organization, and the original source documents have been intentionally omitted or replaced with generic examples. See [LICENSE](LICENSE) for usage terms.
