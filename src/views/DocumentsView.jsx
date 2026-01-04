import React, { useEffect, useState } from 'react';
import { supabase } from '../lib/supabase';
import { FileText, CheckCircle, AlertTriangle, XCircle, Clock, ShieldCheck, ChevronDown, ChevronRight } from 'lucide-react';

export default function DocumentsView() {
    const [documents, setDocuments] = useState([]);
    const [loading, setLoading] = useState(true);
    const [expandedDoc, setExpandedDoc] = useState(null);
    const [qualityChecks, setQualityChecks] = useState({});

    useEffect(() => {
        fetchDocuments();
    }, []);

    async function fetchDocuments() {
        setLoading(true);
        const udId = import.meta.env.VITE_DEFAULT_UD_ID;

        // Fetch docs + related source name
        const { data, error } = await supabase
            .from('documents')
            .select('*, ud_sources(name)')
            .eq('ud_id', udId)
            .order('created_at', { ascending: false });

        if (error) console.error('Error fetching documents:', error);
        else setDocuments(data || []);
        setLoading(false);
    }

    async function toggleExpand(docId) {
        if (expandedDoc === docId) {
            setExpandedDoc(null);
            return;
        }
        setExpandedDoc(docId);

        // Lazy load quality checks if not already loaded
        if (!qualityChecks[docId]) {
            const { data } = await supabase
                .from('quality_checks')
                .select('*')
                .eq('document_id', docId);

            setQualityChecks(prev => ({ ...prev, [docId]: data || [] }));
        }
    }

    // --- Components ---

    const QualityHealth = ({ score, status }) => {
        // Mock score if missing (for demo)
        const finalScore = score ?? (status === 'ok' ? 0.95 : 0.6);
        let color = 'text-green-400';
        let label = 'OK';
        if (finalScore < 0.8) { color = 'text-yellow-400'; label = 'Warning'; }
        if (finalScore < 0.5) { color = 'text-red-400'; label = 'Poor'; }

        return (
            <div className="flex items-center space-x-2">
                <div className={`w-2 h-2 rounded-full ${color === 'text-green-400' ? 'bg-green-500' : color === 'text-yellow-400' ? 'bg-yellow-500' : 'bg-red-500'}`} />
                <span className={`font-mono font-bold ${color}`}>{label}</span>
            </div>
        );
    };

    const StatusBadge = ({ status }) => {
        if (status === 'active') return <span className="bg-green-900/50 text-green-300 px-2 py-0.5 rounded text-xs border border-green-800">ACTIVE</span>;
        if (status === 'superseded') return <span className="bg-orange-900/50 text-orange-300 px-2 py-0.5 rounded text-xs border border-orange-800">SUPERSEDED</span>;
        return <span className="bg-gray-700 text-gray-300 px-2 py-0.5 rounded text-xs">{status}</span>;
    };

    return (
        <div>
            <div className="mb-6">
                <h1 className="mb-1">Gobernanza Documental</h1>
                <p className="text-sm text-gray-400">Control de versiones, calidad y estado de los activos de conocimiento.</p>
            </div>

            {loading ? (
                <div className="flex justify-center py-20"><div className="animate-spin rounded-full h-8 w-8 border-b-2 border-blue-500"></div></div>
            ) : (
                <div className="card !p-0 overflow-hidden border-0 shadow-xl">
                    <table className="w-full text-sm text-left">
                        <thead className="bg-[#1e293b] text-gray-400 border-b border-gray-700 font-medium">
                            <tr>
                                <th className="py-3 pl-4 w-8"></th>
                                <th className="py-3">Título / Fuente</th>
                                <th>Categoría</th>
                                <th>Versión</th>
                                <th>Estado</th>
                                <th>Ingestado</th>
                                <th>Salud (Calidad)</th>
                            </tr>
                        </thead>
                        <tbody className="divide-y divide-gray-800 bg-[#0f172a]">
                            {documents.map((doc) => (
                                <React.Fragment key={doc.id}>
                                    <tr
                                        className={`hover:bg-gray-800/50 cursor-pointer transition-colors ${expandedDoc === doc.id ? 'bg-gray-800' : ''}`}
                                        onClick={() => toggleExpand(doc.id)}
                                    >
                                        <td className="pl-4 text-gray-500">
                                            {expandedDoc === doc.id ? <ChevronDown size={16} /> : <ChevronRight size={16} />}
                                        </td>
                                        <td className="py-3 pr-4">
                                            <div className="font-semibold text-white text-base">{doc.title}</div>
                                            <div className="text-xs text-gray-500 mt-1 flex items-center">
                                                <ShieldCheck size={10} className="mr-1" />
                                                Fuente: <span className="text-blue-400 ml-1">{doc.ud_sources?.name || 'Manual Upload'}</span>
                                            </div>
                                        </td>
                                        <td><span className="bg-gray-800 border border-gray-700 px-2 py-1 rounded text-xs text-gray-300 capitalize">{doc.category}</span></td>
                                        <td className="font-mono text-white">v{doc.version}</td>
                                        <td><StatusBadge status={doc.status} /></td>
                                        <td className="text-gray-400">{new Date(doc.created_at).toLocaleDateString()}</td>
                                        <td><QualityHealth score={doc.quality_score} status={doc.quality_status} /></td>
                                    </tr>

                                    {/* Expanded Detail View */}
                                    {expandedDoc === doc.id && (
                                        <tr className="bg-[#1e293b]/50">
                                            <td colSpan="7" className="p-4 pl-12 border-b border-gray-700 shadow-inner">
                                                <div className="grid grid-cols-2 gap-8">
                                                    <div>
                                                        <h4 className="text-xs font-bold uppercase text-gray-500 mb-3">Auditoría de Calidad</h4>
                                                        {(!qualityChecks[doc.id] || qualityChecks[doc.id].length === 0) ? (
                                                            <p className="text-gray-500 italic text-sm">No quality checks recorded.</p>
                                                        ) : (
                                                            <div className="space-y-2">
                                                                {qualityChecks[doc.id].map(chk => (
                                                                    <div key={chk.id} className="flex justify-between items-center text-sm p-2 bg-gray-900 rounded border border-gray-700">
                                                                        <span className="capitalize text-gray-300">{chk.check_type.replace('_', ' ')}</span>
                                                                        <span className={`px-2 py-0.5 rounded text-xs uppercase font-bold ${chk.status === 'passed' ? 'bg-green-900 text-green-400' : 'bg-red-900 text-red-400'}`}>
                                                                            {chk.status}
                                                                        </span>
                                                                    </div>
                                                                ))}
                                                            </div>
                                                        )}
                                                    </div>
                                                    <div>
                                                        <h4 className="text-xs font-bold uppercase text-gray-500 mb-3">Detalles Técnicos</h4>
                                                        <div className="text-sm space-y-2 text-gray-400">
                                                            <p>ID: <span className="font-mono select-all text-white">{doc.id}</span></p>
                                                            <p>Content Hash: <span className="font-mono select-all text-white">{doc.content_hash || 'N/A'}</span></p>
                                                            <p>Superseded By: <span className="text-white">{doc.superseded_by ? <a href="#" className="underline decoration-dotted">Ver Documento</a> : 'None'}</span></p>
                                                        </div>
                                                    </div>
                                                </div>
                                            </td>
                                        </tr>
                                    )}
                                </React.Fragment>
                            ))}
                            {documents.length === 0 && (
                                <tr><td colSpan="7" className="text-center py-10 opacity-50">No hay documentos ingestados.</td></tr>
                            )}
                        </tbody>
                    </table>
                </div>
            )}
        </div>
    );
}
