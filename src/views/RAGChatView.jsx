import React, { useState, useRef, useEffect } from 'react';
import { supabase } from '../lib/supabase';
import { Send, Bot, User, Search, BookOpen, Layers, History, HelpCircle } from 'lucide-react';

export default function RAGChatView() {
    const [messages, setMessages] = useState([
        { role: 'assistant', content: 'Bienvenido al sistema de conocimiento EUDI. Selecciona un contexto y realiza tu consulta.' }
    ]);
    const [input, setInput] = useState('');
    const [loading, setLoading] = useState(false);
    const [currentContext, setCurrentContext] = useState(null);
    const [contextFilter, setContextFilter] = useState('compliance'); // Default context

    const bottomRef = useRef(null);

    useEffect(() => {
        bottomRef.current?.scrollIntoView({ behavior: 'smooth' });
    }, [messages]);

    const SUGGESTED_QUESTION = "¿Qué roles y obligaciones establece el marco EUDI Wallet para emisores y verificadores conforme a eIDAS2?";

    async function handleSend(e) {
        if (e) e.preventDefault();
        if (!input.trim() || loading) return;

        const userMessage = { role: 'user', content: input };
        setMessages(prev => [...prev, userMessage]);

        // Clear input immediately
        const questionText = input;
        setInput('');

        setLoading(true);
        setCurrentContext(null);

        const startTime = Date.now();

        try {
            const apiKey = import.meta.env.VITE_OPENAI_API_KEY;
            if (!apiKey || apiKey.includes('placeholder')) {
                throw new Error('CONFIG_ERROR: OpenAI API Key no configurada en .env');
            }

            // 1. Generate Embedding
            const embeddingRes = await fetch('https://api.openai.com/v1/embeddings', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${apiKey}` },
                body: JSON.stringify({ model: 'text-embedding-3-large', input: questionText })
            });
            const embeddingData = await embeddingRes.json();
            if (!embeddingData.data) throw new Error('Error embedding: ' + JSON.stringify(embeddingData));
            const embedding = embeddingData.data[0].embedding;

            // 2. Retrieve Context (Supabase)
            const udId = import.meta.env.VITE_DEFAULT_UD_ID;
            const { data: chunks, error } = await supabase.rpc('match_chunks_ud', {
                query_embedding: embedding,
                p_ud_id: udId,
                match_count: 6, // Increased context window
                min_similarity: 0.4
            });

            if (error) throw error;
            setCurrentContext(chunks);

            // 3. Generate Answer (Conservative System Prompt)
            const contextText = chunks.map(c => `[DOC_ID: ${c.document_id}] (Version: ${c.version}) "${c.title}":\n${c.content}`).join('\n\n');

            const completionRes = await fetch('https://api.openai.com/v1/chat/completions', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${apiKey}` },
                body: JSON.stringify({
                    model: 'gpt-4o-mini',
                    messages: [
                        {
                            role: 'system',
                            content: `Actúa como un Auditor Senior de Cumplimiento EUDI/eIDAS.
              
              TU OBJETIVO: Responder a la pregunta del usuario BASÁNDOTE EXCLUSIVAMENTE en el contexto proporcionado.
              
              REGLAS ESTRICTAS:
              1. NO inventes información. Si la respuesta no está en el contexto, di "No encuentro esa información en los documentos monitorizados."
              2. Usa un tono formal, conservador y preciso.
              3. Cita siempre la fuente y versión cuando hagas una afirmación (ej: "Según ARF v1.5...").
              4. Estructura la respuesta con viñetas si es necesario.
              
              CONTEXTO:
              ${contextText}`
                        },
                        { role: 'user', content: questionText }
                    ],
                    temperature: 0.0 // Maximum determinism
                })
            });

            const completionData = await completionRes.json();
            const answer = completionData.choices?.[0]?.message?.content || "Error generating response.";

            // 4. Audit Log (Governance)
            const endTime = Date.now();
            const latency = endTime - startTime;

            const { error: auditError } = await supabase.from('query_audit_logs').insert({
                ud_id: udId,
                question: questionText,
                context: contextFilter,
                response_summary: answer.substring(0, 200) + '...', // Store summary
                cited_documents: chunks.map(c => ({ id: c.document_id, title: c.title, version: c.version })),
                chunks_used: chunks.length,
                model_used: 'gpt-4o-mini',
                embedding_model: 'text-embedding-3-large',
                latency_ms: latency
            });

            if (auditError) console.error("Audit Log Failure:", auditError);

            setMessages(prev => [...prev, { role: 'assistant', content: answer, sources: chunks }]);

        } catch (err) {
            console.error(err);
            setMessages(prev => [...prev, { role: 'assistant', content: `System Error: ${err.message}`, isError: true }]);
        } finally {
            setLoading(false);
        }
    }

    return (
        <div className="flex bg-[#0f172a]" style={{ height: 'calc(100vh - 4rem)' }}>
            {/* LEFT: Chat Interface */}
            <div className="flex-1 flex flex-col border-r border-gray-800">

                {/* Context Header */}
                <div className="p-4 border-b border-gray-700 bg-[#1e293b] flex justify-between items-center shadow-md z-10">
                    <div className="flex items-center gap-3">
                        <Layers className="text-blue-400" size={20} />
                        <div>
                            <label className="text-xs text-gray-400 font-bold uppercase block">Contexto de Consulta</label>
                            <select
                                value={contextFilter}
                                onChange={(e) => setContextFilter(e.target.value)}
                                className="bg-gray-900 border border-gray-700 text-white rounded text-sm px-2 py-1 mt-1 focus:ring-2 focus:ring-blue-500 outline-none"
                            >
                                <option value="compliance">Trabajo Interno / Compliance</option>
                                <option value="tech">Equipo Técnico / Implementación</option>
                                <option value="exec">Resumen Ejecutivo</option>
                            </select>
                        </div>
                    </div>
                    <div className="flex items-center text-xs text-gray-500">
                        <ShieldCheck size={14} className="mr-1 text-green-500" />
                        Governance & Audit Log Active
                    </div>
                </div>

                {/* Message List */}
                <div className="flex-1 overflow-y-auto w-full p-4 space-y-6">
                    {messages.map((msg, i) => (
                        <div key={i} className={`flex ${msg.role === 'user' ? 'justify-end' : 'justify-start'}`}>

                            {msg.role === 'assistant' && (
                                <div className="w-8 h-8 rounded-full bg-blue-900 flex items-center justify-center mr-3 mt-1 shadow-lg">
                                    <Bot size={16} className="text-blue-200" />
                                </div>
                            )}

                            <div className={`max-w-[85%] rounded-xl p-4 shadow-sm ${msg.role === 'user'
                                    ? 'bg-blue-600 text-white rounded-br-none'
                                    : msg.isError
                                        ? 'bg-red-900/20 border border-red-800 text-red-200'
                                        : 'bg-[#1e293b] border border-gray-700 text-gray-100 rounded-bl-none'
                                }`}>
                                {msg.isError && <AlertTriangle size={16} className="mb-2" />}
                                <div className="prose prose-invert prose-sm max-w-none whitespace-pre-wrap leading-relaxed">
                                    {msg.content}
                                </div>

                                {/* Citations Footer */}
                                {msg.sources && msg.sources.length > 0 && (
                                    <div className="mt-4 pt-4 border-t border-gray-700/50">
                                        <p className="text-xs font-bold text-gray-400 uppercase mb-2 flex items-center">
                                            <BookOpen size={12} className="mr-1" /> Fuentes Citadas:
                                        </p>
                                        <div className="grid gap-2">
                                            {msg.sources.slice(0, 3).map((s, idx) => (
                                                <div key={idx} className="bg-gray-800/50 rounded p-2 text-xs flex justify-between items-center border border-gray-700/50">
                                                    <span className="text-blue-200 font-medium truncate flex-1 pr-2" title={s.title}>{s.title}</span>
                                                    <div className="flex items-center gap-2 text-gray-500">
                                                        <span className="bg-gray-700 px-1 rounded text-[10px]">v{s.version}</span>
                                                        <span className="font-mono">{(s.similarity * 100).toFixed(0)}%</span>
                                                    </div>
                                                </div>
                                            ))}
                                        </div>
                                    </div>
                                )}
                            </div>
                        </div>
                    ))}
                    <div ref={bottomRef} />
                </div>

                {/* Input Area */}
                <div className="p-4 border-t border-gray-700 bg-[#1e293b]">
                    {messages.length === 1 && (
                        <div className="mb-4 flex justify-center">
                            <button
                                onClick={() => setInput(SUGGESTED_QUESTION)}
                                className="flex items-center gap-2 bg-blue-900/30 hover:bg-blue-900/50 border border-blue-500/30 text-blue-200 px-4 py-2 rounded-full text-sm transition-all"
                            >
                                <HelpCircle size={14} />
                                Prueba: "{SUGGESTED_QUESTION.substring(0, 40)}..."
                            </button>
                        </div>
                    )}
                    <form onSubmit={handleSend} className="relative flex items-end gap-2 p-2 bg-gray-800 border border-gray-600 rounded-lg focus-within:ring-2 focus-within:ring-blue-500/50 transition-all">
                        <textarea
                            value={input}
                            onChange={(e) => setInput(e.target.value)}
                            onKeyDown={(e) => {
                                if (e.key === 'Enter' && !e.shiftKey) {
                                    e.preventDefault();
                                    handleSend();
                                }
                            }}
                            disabled={loading}
                            placeholder="Escribe tu consulta sobre EUDI Wallet..."
                            className="flex-1 bg-transparent border-0 text-white placeholder-gray-500 focus:ring-0 resize-none py-3 px-2 max-h-32"
                            rows={1}
                            style={{ minHeight: '44px' }}
                        />
                        <button type="submit" disabled={loading || !input.trim()} className="mb-1 p-2 rounded-md bg-blue-600 text-white hover:bg-blue-500 disabled:opacity-50 disabled:bg-gray-700 transition-colors">
                            <Send size={18} />
                        </button>
                    </form>
                    <div className="text-center mt-2 text-[10px] text-gray-500 uppercase font-bold tracking-wider">
                        Powered by EUDI Q&A Agent v2.1 • Audit Log Enabled
                    </div>
                </div>
            </div>

            {/* RIGHT: Debug / Audit Preview (Hidden on small screens) */}
            <div className="w-96 bg-[#0f172a] border-l border-gray-800 hidden xl:flex flex-col">
                <div className="p-4 border-b border-gray-800">
                    <h3 className="text-gray-400 text-xs font-bold uppercase tracking-widest flex items-center">
                        <History size={14} className="mr-2" />
                        Live Audit Stream
                    </h3>
                </div>

                <div className="flex-1 p-4 overflow-y-auto space-y-4">
                    {loading && (
                        <div className="animate-pulse bg-blue-900/20 border border-blue-800/50 p-4 rounded-lg">
                            <div className="h-2 bg-blue-800/50 rounded w-1/3 mb-3"></div>
                            <div className="h-16 bg-blue-800/20 rounded"></div>
                        </div>
                    )}

                    {currentContext && (
                        <div>
                            <div className="flex justify-between items-center mb-2">
                                <span className="text-xs font-bold text-gray-500">RETRIEVED CHUNKS</span>
                                <span className="bg-blue-900 text-blue-300 text-[10px] px-1.5 py-0.5 rounded-full">{currentContext.length}</span>
                            </div>
                            <div className="space-y-2">
                                {currentContext.map((c, i) => (
                                    <div key={i} className="group p-3 bg-gray-800/40 hover:bg-gray-800 rounded border border-gray-800 hover:border-gray-600 transition-all cursor-help">
                                        <div className="flex justify-between text-blue-400 font-bold text-xs mb-1">
                                            <span className="truncate w-3/4" title={c.title}>{c.title}</span>
                                            <span className="font-mono">{(c.similarity * 100).toFixed(0)}%</span>
                                        </div>
                                        <p className="text-[10px] text-gray-500 line-clamp-3 group-hover:text-gray-300">{c.content}</p>
                                    </div>
                                ))}
                            </div>
                        </div>
                    )}
                </div>
            </div>
        </div>
    );
}
