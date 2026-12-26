import { Crosshair, EyeOff, Focus, Hand, Layers, PenTool, Ruler, ZoomIn } from 'lucide-react';

interface FeatureSpec {
  index: string;
  title: string;
  mechanism: string;
  benefit: string;
  icon: typeof Crosshair;
}

const ADVANCED_FEATURES: FeatureSpec[] = [
  {
    index: '01',
    title: 'Interactive Straightedge Ruler',
    mechanism: 'Translucent millimeter ruler overlay with drag-to-place, two-finger rotation, and quick 0°/45°/90° angle snaps.',
    benefit: 'Projects Pen, Marker, Line, and Arrow strokes cleanly onto the ruler edge for razor-sharp straight lines.',
    icon: Ruler,
  },
  {
    index: '02',
    title: 'Expressive Nib, Size & Ink Density',
    mechanism: '5 nib tips (Round, Fountain Calligraphy, Chisel, Dashed, Fine) paired with XS–XL size presets and 20%–100% ink opacity.',
    benefit: 'Switch seamlessly from subtle light-opacity highlights to bold technical callouts or fountain-pen notes.',
    icon: PenTool,
  },
  {
    index: '03',
    title: 'Organized 4-Group Thumb Dock',
    mechanism: 'Groups all tools into Draw, Shapes, Focus, and Edit tabs with evenly spaced 48pt targets inside the bottom thumb arc.',
    benefit: 'Eliminates horizontal icon hunting on iPhone 11 Pro Max (6.5") through iPhone 16 Pro Max (6.9") displays.',
    icon: Hand,
  },
  {
    index: '04',
    title: 'Finger-Offset Precision Loupe',
    mechanism: 'Floats a 2.4x zoomed circular lens 94pt above your thumb while dragging arrows, crop corners, or boxes.',
    benefit: 'Eliminates finger occlusion on large displays so arrowheads land on the exact pixel.',
    icon: Crosshair,
  },
  {
    index: '05',
    title: 'On-Device Apple Vision Privacy Guard',
    mechanism: 'Runs VNDetectFaceRectanglesRequest + VNRecognizeTextRequest locally via Neural Engine to flag faces, phones, emails, and IDs.',
    benefit: 'One-tap CoreImage CIPixellate redaction before sharing screenshots externally—zero cloud uploads.',
    icon: EyeOff,
  },
  {
    index: '06',
    title: 'Spotlight Focus & Magnifier Lens',
    mechanism: 'Even-odd fill dimming punches out focal areas while circular Magnifier lenses render crisp 2.2x callout details.',
    benefit: 'Directs reader attention immediately in bug reports, design reviews, and mobile tutorials.',
    icon: Focus,
  },
  {
    index: '07',
    title: 'Smart 45°/90° Angle Snap & Step Badges',
    mechanism: 'Automatically straightens near-horizontal/vertical/diagonal arrows within ±6.5° and auto-numbers tutorial steps.',
    benefit: 'Produces clean, diagram-grade markups in half the taps compared to manual freehand alignment.',
    icon: ZoomIn,
  },
  {
    index: '08',
    title: 'Non-Destructive Vector History',
    mechanism: 'Stores normalized [0, 1] vector shapes, nib styles, and opacity separately from the full-resolution photo.',
    benefit: 'Reopen any past markup to reposition arrows, change nib weight, or remove a blur anytime.',
    icon: Layers,
  },
];

export function AdvancedFeaturesPanel() {
  return (
    <section className="mx-auto max-w-6xl px-6 py-8">
      <div className="mb-8 border-b border-slate-200 pb-5">
        <h2 className="text-2xl font-bold tracking-tight text-slate-900">
          Beyond Classic Skitch: Pro Ergonomics for iPhone 11 Pro Max+
        </h2>
        <p className="mt-1 max-w-2xl text-sm text-slate-600">
          Built around Skitch&apos;s fast visual vocabulary with a precision straightedge ruler, calligraphic nibs, organized 4-group toolbar, and on-device Vision privacy guard.
        </p>
      </div>

      <div className="grid grid-cols-1 gap-6 md:grid-cols-2 lg:grid-cols-4">
        {ADVANCED_FEATURES.map((item) => {
          const Icon = item.icon;
          return (
            <article
              key={item.index}
              className="flex flex-col justify-between rounded-xl border border-slate-200 bg-white p-5"
            >
              <div>
                <div className="mb-3.5 flex items-center justify-between">
                  <span className="font-mono text-xs font-semibold text-rose-600 tabular-nums">
                    {item.index}.
                  </span>
                  <Icon className="h-4 w-4 text-slate-700" />
                </div>
                <h3 className="text-sm font-bold text-slate-900">{item.title}</h3>
                <p className="mt-2 text-xs leading-relaxed text-slate-600">
                  {item.mechanism}
                </p>
              </div>
              <div className="mt-4 border-t border-slate-100 pt-3 text-[11px] font-medium text-slate-800">
                {item.benefit}
              </div>
            </article>
          );
        })}
      </div>
    </section>
  );
}
