import { useState } from 'react';
import { Check, Copy, FileCode2 } from 'lucide-react';

import projectYml from '../../ios/project.yml?raw';
import infoPlist from '../../ios/SnapMark/Info.plist?raw';
import snapMarkAppSwift from '../../ios/SnapMark/SnapMarkApp.swift?raw';
import annotationModelsSwift from '../../ios/SnapMark/Models/AnnotationModels.swift?raw';
import visionPrivacyEngineSwift from '../../ios/SnapMark/Services/VisionPrivacyEngine.swift?raw';
import canvasRendererSwift from '../../ios/SnapMark/Services/CanvasRenderer.swift?raw';
import localProjectStoreSwift from '../../ios/SnapMark/Services/LocalProjectStore.swift?raw';
import editorViewModelSwift from '../../ios/SnapMark/ViewModels/EditorViewModel.swift?raw';
import editorCanvasViewSwift from '../../ios/SnapMark/Views/EditorCanvasView.swift?raw';
import thumbZoneToolbarViewSwift from '../../ios/SnapMark/Views/ThumbZoneToolbarView.swift?raw';
import editorContainerViewSwift from '../../ios/SnapMark/Views/EditorContainerView.swift?raw';
import homeImportViewSwift from '../../ios/SnapMark/Views/HomeImportView.swift?raw';
import privacyScanSheetSwift from '../../ios/SnapMark/Views/PrivacyScanSheet.swift?raw';
import snapMarkTestsSwift from '../../ios/SnapMarkTests/SnapMarkTests.swift?raw';
import appIconContentsJson from '../../ios/SnapMark/Assets.xcassets/AppIcon.appiconset/Contents.json?raw';

interface SourceFileEntry {
  path: string;
  role: string;
  language: string;
  content: string;
}

const SOURCE_FILES: SourceFileEntry[] = [
  {
    path: 'ios/project.yml',
    role: 'XcodeGen specification targeting iOS 16.0+ & Swift 5.9',
    language: 'YAML',
    content: projectYml,
  },
  {
    path: 'ios/SnapMark/SnapMarkApp.swift',
    role: 'SwiftUI entry point and tint configuration',
    language: 'Swift',
    content: snapMarkAppSwift,
  },
  {
    path: 'ios/SnapMark/Models/AnnotationModels.swift',
    role: 'Codable vector layers, normalized hit-testing, and privacy structs',
    language: 'Swift',
    content: annotationModelsSwift,
  },
  {
    path: 'ios/SnapMark/Services/VisionPrivacyEngine.swift',
    role: 'On-device Apple Vision face & sensitive text scanner',
    language: 'Swift',
    content: visionPrivacyEngineSwift,
  },
  {
    path: 'ios/SnapMark/Services/CanvasRenderer.swift',
    role: 'High-resolution CoreGraphics & CoreImage export renderer',
    language: 'Swift',
    content: canvasRendererSwift,
  },
  {
    path: 'ios/SnapMark/Services/LocalProjectStore.swift',
    role: 'Non-destructive JSON + image local project history',
    language: 'Swift',
    content: localProjectStoreSwift,
  },
  {
    path: 'ios/SnapMark/ViewModels/EditorViewModel.swift',
    role: 'Undo/Redo stack, 45°/90° angle snap, loupe & export state',
    language: 'Swift',
    content: editorViewModelSwift,
  },
  {
    path: 'ios/SnapMark/Views/EditorCanvasView.swift',
    role: 'Live SwiftUI Canvas, magnifier lens & finger-offset loupe',
    language: 'Swift',
    content: editorCanvasViewSwift,
  },
  {
    path: 'ios/SnapMark/Views/ThumbZoneToolbarView.swift',
    role: 'One-handed thumb-zone dock for iPhone 11 Pro Max+',
    language: 'Swift',
    content: thumbZoneToolbarViewSwift,
  },
  {
    path: 'ios/SnapMark/Views/EditorContainerView.swift',
    role: 'Top actions, Privacy sheet, Share sheet & toast container',
    language: 'Swift',
    content: editorContainerViewSwift,
  },
  {
    path: 'ios/SnapMark/Views/HomeImportView.swift',
    role: 'Clipboard banner, PhotosPicker, Camera & recent projects',
    language: 'Swift',
    content: homeImportViewSwift,
  },
  {
    path: 'ios/SnapMark/Views/PrivacyScanSheet.swift',
    role: 'Interactive toggle list for Vision-detected sensitive items',
    language: 'Swift',
    content: privacyScanSheetSwift,
  },
  {
    path: 'ios/SnapMark/Info.plist',
    role: 'Photo Library & Camera permission keys',
    language: 'XML',
    content: infoPlist,
  },
  {
    path: 'ios/SnapMark/Assets.xcassets/AppIcon.appiconset/Contents.json',
    role: '1024x1024 universal iOS AppIcon asset catalog manifest',
    language: 'JSON',
    content: appIconContentsJson,
  },
  {
    path: 'ios/SnapMarkTests/SnapMarkTests.swift',
    role: 'XCTest suite executed automatically in GitHub Actions',
    language: 'Swift',
    content: snapMarkTestsSwift,
  },
];

export function SwiftSourceViewer() {
  const [selectedPath, setSelectedPath] = useState<string>(SOURCE_FILES[2].path);
  const [copied, setCopied] = useState(false);

  const activeFile = SOURCE_FILES.find((f) => f.path === selectedPath) ?? SOURCE_FILES[0];
  const lines = activeFile.content.split('\n');

  const handleCopy = async () => {
    try {
      await navigator.clipboard.writeText(activeFile.content);
      setCopied(true);
      setTimeout(() => setCopied(false), 1800);
    } catch {
      // Clipboard API fallback ignored if denied
    }
  };

  return (
    <section className="mx-auto max-w-6xl px-6 py-8">
      <div className="mb-6 flex flex-wrap items-end justify-between gap-4 border-b border-slate-200 pb-5">
        <div>
          <h2 className="text-2xl font-bold tracking-tight text-slate-900">
            Native SwiftUI Source Code
          </h2>
          <p className="mt-1 text-sm text-slate-600">
            Complete iOS 16.0+ Swift 5.9 project ready for XcodeGen and GitHub Actions on macOS 15.
          </p>
        </div>
        <div className="text-xs text-slate-500 tabular-nums">
          <span>{SOURCE_FILES.length} files</span>
          <span aria-hidden="true" className="mx-2">·</span>
          <span>Swift 5.9</span>
          <span aria-hidden="true" className="mx-2">·</span>
          <span>Zero external CocoaPods/SPM dependencies</span>
        </div>
      </div>

      <div className="grid grid-cols-1 gap-6 lg:grid-cols-12">
        {/* File Tree */}
        <aside className="lg:col-span-4">
          <div className="rounded-xl border border-slate-200 bg-white">
            <div className="border-b border-slate-200 px-4 py-3 text-xs font-semibold text-slate-700">
              Project Tree
            </div>
            <div className="divide-y divide-slate-100">
              {SOURCE_FILES.map((file) => {
                const isSelected = file.path === activeFile.path;
                const shortName = file.path.split('/').pop() ?? file.path;
                const dirPath = file.path.slice(0, file.path.length - shortName.length);
                return (
                  <button
                    key={file.path}
                    type="button"
                    onClick={() => setSelectedPath(file.path)}
                    className={`flex w-full items-start gap-3 px-4 py-3 text-left transition-colors ${
                      isSelected
                        ? 'bg-rose-50/70 text-slate-900'
                        : 'text-slate-700 hover:bg-slate-50'
                    }`}
                  >
                    <FileCode2
                      className={`mt-0.5 h-4 w-4 shrink-0 ${
                        isSelected ? 'text-rose-600' : 'text-slate-400'
                      }`}
                    />
                    <div className="min-w-0 flex-1">
                      <div className="truncate font-mono text-xs font-semibold">
                        {shortName}
                      </div>
                      <div className="truncate text-[11px] text-slate-500">
                        {dirPath}
                      </div>
                    </div>
                  </button>
                );
              })}
            </div>
          </div>
        </aside>

        {/* Code Viewer */}
        <div className="lg:col-span-8">
          <div className="overflow-hidden rounded-xl border border-slate-200 bg-slate-950 text-slate-100">
            <div className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-800 bg-slate-900 px-4 py-3">
              <div className="min-w-0">
                <div className="truncate font-mono text-xs font-semibold text-white">
                  {activeFile.path}
                </div>
                <div className="truncate text-xs text-slate-400">
                  {activeFile.role} · {lines.length} lines
                </div>
              </div>
              <button
                type="button"
                onClick={handleCopy}
                className="inline-flex shrink-0 items-center gap-1.5 rounded-lg border border-slate-700 bg-slate-800 px-3 py-1.5 text-xs font-medium text-slate-200 transition-colors hover:bg-slate-700 whitespace-nowrap"
              >
                {copied ? (
                  <>
                    <Check className="h-3.5 w-3.5 text-emerald-400" />
                    <span>Copied</span>
                  </>
                ) : (
                  <>
                    <Copy className="h-3.5 w-3.5" />
                    <span>Copy File</span>
                  </>
                )}
              </button>
            </div>

            <div className="max-h-[640px] overflow-auto p-4 font-mono text-xs leading-relaxed">
              <table className="w-full border-collapse">
                <tbody>
                  {lines.map((line, idx) => (
                    <tr key={idx} className="hover:bg-slate-900/60">
                      <td className="w-10 select-none pr-4 text-right text-slate-600 tabular-nums">
                        {idx + 1}
                      </td>
                      <td className="whitespace-pre text-slate-200">{line || ' '}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}
