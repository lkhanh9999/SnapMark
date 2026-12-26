/**
 * @license
 * SPDX-License-Identifier: Apache-2.0
 */

import { useCallback, useRef, useState } from 'react';
import { IosSimulator } from './components/IosSimulator';
import { AdvancedFeaturesPanel } from './components/AdvancedFeaturesPanel';
import { SwiftSourceViewer } from './components/SwiftSourceViewer';
import { CiWorkflowPanel } from './components/CiWorkflowPanel';

type ActiveTab = 'simulator' | 'features' | 'source' | 'ci';

export default function App() {
  const [activeTab, setActiveTab] = useState<ActiveTab>('simulator');
  const exporterRef = useRef<(() => void) | null>(null);

  const registerExporter = useCallback((fn: () => void) => {
    exporterRef.current = fn;
  }, []);

  const handlePrimaryExport = () => {
    if (activeTab !== 'simulator') {
      setActiveTab('simulator');
      window.setTimeout(() => exporterRef.current?.(), 80);
    } else {
      exporterRef.current?.();
    }
  };

  return (
    <div className="min-h-screen bg-slate-50 text-slate-900 flex flex-col">
      {/* 3-Zone Top Bar Contract */}
      <header className="sticky top-0 z-30 border-b border-slate-200 bg-white/95 backdrop-blur">
        <div className="mx-auto flex max-w-6xl items-center justify-between gap-8 px-6 py-4">
          {/* Zone 1: Single-line Wordmark + App Icon */}
          <button
            type="button"
            onClick={() => setActiveTab('simulator')}
            className="flex items-center gap-2.5 font-display text-lg font-extrabold tracking-tight text-slate-900 whitespace-nowrap shrink-0"
          >
            <img
              src="/src/assets/images/snapmark_app_icon_1798302288714.jpg"
              alt="SnapMark iOS App Icon"
              referrerPolicy="no-referrer"
              className="h-8 w-8 rounded-[9px] border border-slate-200/80 object-cover shadow-sm"
            />
            <span>SnapMark</span>
          </button>

          {/* Zone 2: 4 Single-line Navigation Links */}
          <nav className="flex items-center gap-6 overflow-x-auto text-sm font-medium text-slate-600">
            <button
              type="button"
              onClick={() => setActiveTab('simulator')}
              className={`border-b-2 py-1 transition-colors whitespace-nowrap shrink-0 ${
                activeTab === 'simulator'
                  ? 'border-rose-600 text-slate-900'
                  : 'border-transparent hover:text-slate-900'
              }`}
            >
              Simulator
            </button>
            <button
              type="button"
              onClick={() => setActiveTab('features')}
              className={`border-b-2 py-1 transition-colors whitespace-nowrap shrink-0 ${
                activeTab === 'features'
                  ? 'border-rose-600 text-slate-900'
                  : 'border-transparent hover:text-slate-900'
              }`}
            >
              Pro Features
            </button>
            <button
              type="button"
              onClick={() => setActiveTab('source')}
              className={`border-b-2 py-1 transition-colors whitespace-nowrap shrink-0 ${
                activeTab === 'source'
                  ? 'border-rose-600 text-slate-900'
                  : 'border-transparent hover:text-slate-900'
              }`}
            >
              Swift Source
            </button>
            <button
              type="button"
              onClick={() => setActiveTab('ci')}
              className={`border-b-2 py-1 transition-colors whitespace-nowrap shrink-0 ${
                activeTab === 'ci'
                  ? 'border-rose-600 text-slate-900'
                  : 'border-transparent hover:text-slate-900'
              }`}
            >
              macOS 15 CI
            </button>
          </nav>

          {/* Zone 3: 1 Primary CTA */}
          <div className="shrink-0">
            <button
              type="button"
              onClick={handlePrimaryExport}
              className="rounded-lg bg-slate-900 px-4 py-2 text-xs font-semibold text-white transition-colors hover:bg-slate-800 whitespace-nowrap shrink-0"
            >
              Export PNG
            </button>
          </div>
        </div>
      </header>

      <main className="flex-1">
        {activeTab === 'simulator' && <IosSimulator onRegisterExporter={registerExporter} />}
        {activeTab === 'features' && <AdvancedFeaturesPanel />}
        {activeTab === 'source' && <SwiftSourceViewer />}
        {activeTab === 'ci' && <CiWorkflowPanel />}
      </main>

      <footer className="border-t border-slate-200 bg-white py-5">
        <div className="mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-4 px-6 text-xs text-slate-500">
          <span>SnapMark for iOS · Native SwiftUI &amp; Vision Markup App</span>
          <span>Compatible with iPhone 11 Pro Max and newer · iOS 16.0+ · Built on macOS 15</span>
        </div>
      </footer>
    </div>
  );
}
