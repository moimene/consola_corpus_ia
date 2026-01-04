import React from 'react';
import { Routes, Route, NavLink } from 'react-router-dom';
import { LayoutDashboard, FileText, MessageSquare } from 'lucide-react';
import SourcesView from './views/SourcesView';
import DocumentsView from './views/DocumentsView';
import RAGChatView from './views/RAGChatView';

export default function App() {
    return (
        <div className="app-container">
            <aside className="sidebar">
                <h2 className="mb-6 text-xl font-bold text-white px-2">EUDI Knowledge</h2>

                <nav>
                    <NavLink to="/" className={({ isActive }) => `nav-link ${isActive ? 'active' : ''}`}>
                        <LayoutDashboard size={20} />
                        <span>Fuentes</span>
                    </NavLink>

                    <NavLink to="/documents" className={({ isActive }) => `nav-link ${isActive ? 'active' : ''}`}>
                        <FileText size={20} />
                        <span>Documentos</span>
                    </NavLink>

                    <NavLink to="/search" className={({ isActive }) => `nav-link ${isActive ? 'active' : ''}`}>
                        <MessageSquare size={20} />
                        <span>Consulta (RAG)</span>
                    </NavLink>
                </nav>
            </aside>

            <main className="main-content">
                <Routes>
                    <Route path="/" element={<SourcesView />} />
                    <Route path="/documents" element={<DocumentsView />} />
                    <Route path="/search" element={<RAGChatView />} />
                </Routes>
            </main>
        </div>
    );
}
