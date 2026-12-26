import { useState } from 'react';
import { Check, Copy, GitBranch, Terminal } from 'lucide-react';
import workflowYml from '../../.github/workflows/ios-build.yml?raw';

interface DeviceRow {
  device: string;
  screen: string;
  resolution: string;
  minIos: string;
  supportStatus: string;
}

const COMPATIBILITY_MATRIX: DeviceRow[] = [
  {
    device: 'iPhone 11 Pro Max',
    screen: '6.5" Super Retina XDR (Notch)',
    resolution: '1242 × 2688 px',
    minIos: 'iOS 16.0+',
    supportStatus: 'Verified Baseline',
  },
  {
    device: 'iPhone 12 Pro Max / 13 Pro Max',
    screen: '6.7" Super Retina XDR',
    resolution: '1284 × 2778 px',
    minIos: 'iOS 16.0+',
    supportStatus: 'Full 120Hz ProMotion',
  },
  {
    device: 'iPhone 14 Pro Max / 15 Pro Max',
    screen: '6.7" Dynamic Island',
    resolution: '1290 × 2796 px',
    minIos: 'iOS 16.0+',
    supportStatus: 'Full Dynamic Island Safe Area',
  },
  {
    device: 'iPhone 16 Pro Max & Newer',
    screen: '6.9" Dynamic Island',
    resolution: '1320 × 2868 px',
    minIos: 'iOS 18.0+',
    supportStatus: 'Adaptive Vector Scaling',
  },
];

export function CiWorkflowPanel() {
  const [copied, setCopied] = useState(false);

  const handleCopyWorkflow = async () => {
    try {
      await navigator.clipboard.writeText(workflowYml);
      setCopied(true);
      setTimeout(() => setCopied(false), 1800);
    } catch {
      // Ignore clipboard permission errors
    }
  };

  return (
    <section className="mx-auto max-w-6xl px-6 py-8">
      <div className="mb-8 border-b border-slate-200 pb-5">
        <h2 className="text-2xl font-bold tracking-tight text-slate-900">
          GitHub Actions Pipeline on macOS 15
        </h2>
        <p className="mt-1 max-w-2xl text-sm text-slate-600">
          Sync this workspace to GitHub to trigger automated XcodeGen project generation, XCTest verification, and unsigned iOS 16+ IPA packaging on Apple Silicon macOS 15 runners.
        </p>
      </div>

      {/* 3-Step Workflow Explanation */}
      <div className="mb-10 grid grid-cols-1 gap-6 md:grid-cols-3">
        <div className="rounded-xl border border-slate-200 bg-white p-5">
          <div className="mb-2 text-xs font-semibold text-rose-600 tabular-nums">01. GitHub Sync</div>
          <h3 className="text-base font-bold text-slate-900">Push Swift &amp; Workflow Files</h3>
          <p className="mt-2 text-sm leading-relaxed text-slate-600">
            Use AI Studio&apos;s GitHub Sync action to push <span className="font-mono text-xs text-slate-800">ios/</span> and <span className="font-mono text-xs text-slate-800">.github/workflows/ios-build.yml</span> directly to your repository.
          </p>
        </div>

        <div className="rounded-xl border border-slate-200 bg-white p-5">
          <div className="mb-2 text-xs font-semibold text-rose-600 tabular-nums">02. macOS 15 Runner</div>
          <h3 className="text-base font-bold text-slate-900">XcodeGen &amp; Simulator Tests</h3>
          <p className="mt-2 text-sm leading-relaxed text-slate-600">
            The <span className="font-mono text-xs text-slate-800">macos-15</span> VM installs XcodeGen, builds <span className="font-mono text-xs text-slate-800">SnapMark.xcodeproj</span>, and runs <span className="font-mono text-xs text-slate-800">SnapMarkTests</span> on a Pro Max Simulator.
          </p>
        </div>

        <div className="rounded-xl border border-slate-200 bg-white p-5">
          <div className="mb-2 text-xs font-semibold text-rose-600 tabular-nums">03. IPA Artifact</div>
          <h3 className="text-base font-bold text-slate-900">Download iOS 16+ Build</h3>
          <p className="mt-2 text-sm leading-relaxed text-slate-600">
            GitHub uploads <span className="font-mono text-xs text-slate-800">SnapMark-iOS16-Unsigned.ipa</span> ready for Xcode signing, AltStore, or TestFlight provisioning.
          </p>
        </div>
      </div>

      {/* Compatibility Matrix */}
      <div className="mb-10 overflow-hidden rounded-xl border border-slate-200 bg-white">
        <div className="flex items-center justify-between border-b border-slate-200 px-5 py-3.5">
          <h3 className="text-sm font-bold text-slate-900">iPhone Pro Max &amp; iOS 16+ Compatibility Matrix</h3>
          <span className="text-xs text-slate-500 tabular-nums">Deployment Target: 16.0</span>
        </div>
        <div className="overflow-x-auto">
          <table className="w-full text-left text-sm">
            <thead className="border-b border-slate-200 bg-slate-50 text-xs font-semibold text-slate-600">
              <tr>
                <th className="px-5 py-3">Device Family</th>
                <th className="px-5 py-3">Display &amp; Safe Area</th>
                <th className="px-5 py-3">Native Resolution</th>
                <th className="px-5 py-3">Minimum OS</th>
                <th className="px-5 py-3">Optimization</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100 text-slate-700">
              {COMPATIBILITY_MATRIX.map((row) => (
                <tr key={row.device} className="hover:bg-slate-50/70">
                  <td className="px-5 py-3.5 font-semibold text-slate-900">{row.device}</td>
                  <td className="px-5 py-3.5">{row.screen}</td>
                  <td className="px-5 py-3.5 font-mono text-xs tabular-nums">{row.resolution}</td>
                  <td className="px-5 py-3.5 font-mono text-xs tabular-nums">{row.minIos}</td>
                  <td className="px-5 py-3.5 text-slate-600">{row.supportStatus}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>

      {/* Workflow YAML */}
      <div className="overflow-hidden rounded-xl border border-slate-200 bg-slate-950 text-slate-100">
        <div className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-800 bg-slate-900 px-4 py-3">
          <div className="flex items-center gap-2 font-mono text-xs font-semibold text-white">
            <GitBranch className="h-4 w-4 text-rose-400" />
            <span>.github/workflows/ios-build.yml</span>
          </div>
          <div className="flex items-center gap-3">
            <span className="inline-flex items-center gap-1.5 text-xs text-slate-400">
              <Terminal className="h-3.5 w-3.5" />
              <span>runs-on: macos-15</span>
            </span>
            <button
              type="button"
              onClick={handleCopyWorkflow}
              className="inline-flex items-center gap-1.5 rounded-lg border border-slate-700 bg-slate-800 px-3 py-1.5 text-xs font-medium text-slate-200 transition-colors hover:bg-slate-700 whitespace-nowrap"
            >
              {copied ? (
                <>
                  <Check className="h-3.5 w-3.5 text-emerald-400" />
                  <span>Copied</span>
                </>
              ) : (
                <>
                  <Copy className="h-3.5 w-3.5" />
                  <span>Copy YAML</span>
                </>
              )}
            </button>
          </div>
        </div>
        <pre className="max-h-[460px] overflow-auto p-4 font-mono text-xs leading-relaxed text-slate-200">
          {workflowYml}
        </pre>
      </div>
    </section>
  );
}
