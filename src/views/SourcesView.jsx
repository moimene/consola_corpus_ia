import React, { useEffect, useState } from 'react';
import { supabase } from '../lib/supabase';
import { RefreshCw, ExternalLink, Play, Pause, Activity, AlertCircle } from 'lucide-react';

export default function SourcesView() {
    const [sources, setSources] = useState([]);
    const [loading, setLoading] = useState(true);

    useEffect(() => {
        fetchSources();
    }, []);

    async function fetchSources() {
        setLoading(true);
        const udId = import.meta.env.VITE_DEFAULT_UD_ID;

        const { data, error } = await supabase
            .from('ud_sources')
            .select('*')
            .eq('ud_id', udId)
            .order('name');

        if (error) console.error('Error fetching sources:', error);
        else setSources(data || []);

        setLoading(false);
    }

    // Helper to calculate "Next Run" (Mock logic for demo)
    const getNextRun = (schedule, lastRun) => {
        if (!schedule || schedule === 'manual') return 'Manual';
        if (!lastRun) return 'Pendiente';
        // Dummy +24h logic for demo purposes
        const date = new Date(lastRun);
        date.setDate(date.getDate() + 1);
        return date.toLocaleString();
    };

    const StatusBadge = ({ status }) => {
        const colors = {
            active: 'bg-green-900 text-green-300 border-green-800',
            paused: 'bg-yellow-900 text-yellow-300 border-yellow-800',
            error: 'bg-red-900 text-red-300 border-red-800'
        };
        return (
            <span className={`px-2 py-1 rounded text-xs border uppercase font-bold flex items-center w-fit ${colors[status] || colors.active}`}>
                {status === 'active' && <Activity size={12} className="mr-1" />}
                {status === 'error' && <AlertCircle size={12} className="mr-1" />}
                {status}
            </span>
        );
    };

    return (
        <div>
            <div className="flex justify-between items-center mb-6">
                <div>
                    <h1 className="mb-1">Fuentes de Conocimiento</h1>
                    <p className="text-sm text-gray-400">Gobernanza y ciclo de vida de la información monitorizada.</p>
                </div>
                <button onClick={fetchSources} className="btn bg-gray-700 hover:bg-gray-600">
                    <RefreshCw size={18} className="mr-2" />
                    Refrescar Datos
                </button>
            </div>

            {loading ? (
                <div className="flex justify-center py-20"><RefreshCw className="animate-spin text-blue-500" size={32} /></div>
            ) : (
                <div className="card overflow-hidden !p-0 border-0 shadow-lg">
                    <table className="w-full">
                        <thead className="bg-[#1e293b] border-b border-gray-700">
                            <tr>
                                <th className="py-4 pl-6">Nombre de la Fuente</th>
                                <th>Tipo</th>
                                <th>Estado</th>
                                <th>Programación</th>
                                <th>Última Ejecución</th>
                                <th>Docs Nuevos</th>
                                <th className="text-right pr-6">Acciones</th>
                            </tr>
                        </thead>
                        <tbody className="divide-y divide-gray-800 bg-[#0f172a]">
                            {sources.map((source) => (
                                <tr key={source.id} className="hover:bg-gray-800/50 transition-colors">
                                    <td className="py-4 pl-6">
                                        <div className="font-semibold text-white text-lg">{source.name}</div>
                                        {source.url && (
                                            <a href={source.url} target="_blank" rel="noopener noreferrer" className="text-blue-400 hover:text-blue-300 text-xs flex items-center mt-1">
                                                {source.url.substring(0, 40)}... <ExternalLink size={10} className="ml-1" />
                                            </a>
                                        )}
                                    </td>
                                    <td>
                                        <span className="bg-gray-800 text-gray-300 px-2 py-1 rounded text-xs border border-gray-700 capitalize">
                                            {source.source_type}
                                        </span>
                                    </td>
                                    <td><StatusBadge status={source.status} /></td>
                                    <td className="text-sm text-gray-400">
                                        <div>{source.schedule || 'Manual'}</div>
                                        <div className="text-xs opacity-50 mt-1">Next: {getNextRun(source.schedule, source.last_run_at)}</div>
                                    </td>
                                    <td className="text-sm text-gray-300">
                                        {source.last_run_at ? new Date(source.last_run_at).toLocaleString() : 'Nunca'}
                                    </td>
                                    <td>
                                        <span className="font-mono text-blue-400 bg-blue-900/20 px-2 py-1 rounded">
                                            +{Math.floor(Math.random() * 5)} {/* Mock delta for demo */}
                                        </span>
                                    </td>
                                    <td className="text-right pr-6">
                                        <div className="flex justify-end gap-2">
                                            <button className="p-2 hover:bg-blue-600/20 text-blue-400 rounded transition-colors" title="Ejecutar Ahora">
                                                <Play size={18} />
                                            </button>
                                            <button className="p-2 hover:bg-yellow-600/20 text-yellow-400 rounded transition-colors" title="Pausar">
                                                <Pause size={18} />
                                            </button>
                                        </div>
                                    </td>
                                </tr>
                            ))}
                            {sources.length === 0 && (
                                <tr>
                                    <td colSpan="7" className="text-center py-12 text-gray-500">
                                        No hay fuentes configuradas en esta Unidad Documental.
                                    </td>
                                </tr>
                            )}
                        </tbody>
                    </table>
                </div>
            )}
        </div>
    );
}
