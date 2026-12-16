# Drone Fleet Chat AI upgrade

Work in the Chat-ai branch only. Preserve main and the existing Supabase database. Use the existing Gemini server-side API key and authenticated Supabase client. Planned improvements: allowlisted read-only queries across fleet tables and views, filtering, grouping, aggregation, and multi-turn questions. Validate using Vercel Preview before merging. Do not rerun the seed SQL (it drops existing tables).
