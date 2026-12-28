import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  ArrowLeftRight,
  ArrowUpRight,
  Circle,
  Copy,
  Crosshair,
  Download,
  Droplet,
  Eye,
  EyeOff,
  Focus,
  Grid3X3,
  Hand,
  Highlighter,
  Layers,
  Minus,
  MousePointer,
  PenTool,
  Plus,
  Redo2,
  RotateCcw,
  RotateCw,
  Ruler,
  ScanEye,
  SlidersHorizontal,
  Square,
  Trash2,
  Type,
  Undo2,
  Upload,
  ZoomIn,
  ZoomOut,
} from 'lucide-react';
import {
  AnnotationTool,
  COLOR_PRESETS,
  DeviceFrameModel,
  NormPoint,
  PEN_NIB_STYLES,
  PenNibStyle,
  PrivacyCandidate,
  RulerConfig,
  SampleScene,
  STROKE_SIZE_PRESETS,
  ToolGroup,
  WebAnnotation,
} from '../types/annotation';

const SAMPLE_SCENES: SampleScene[] = [
  {
    id: 'expense-ui',
    label: 'Expense App UI',
    imageUrl: '/src/assets/images/sample_ui_dashboard_1798300819483.jpg',
    defaultAnnotations: [
      {
        id: 'demo-arrow-1',
        tool: 'arrow',
        start: { x: 0.72, y: 0.25 },
        end: { x: 0.44, y: 0.145 },
        points: [],
        color: '#FF2D55',
        strokeWidth: 5,
        nibStyle: 'round',
        opacity: 1,
        text: '',
        stepNumber: 1,
        magnification: 2.2,
      },
      {
        id: 'demo-step-1',
        tool: 'stepBadge',
        start: { x: 0.84, y: 0.625 },
        end: { x: 0.84, y: 0.625 },
        points: [],
        color: '#0A84FF',
        strokeWidth: 5,
        nibStyle: 'round',
        opacity: 1,
        text: '',
        stepNumber: 1,
        magnification: 2.2,
      },
    ],
    privacyCandidates: [
      {
        id: 'priv-face-1',
        category: 'Face',
        label: 'Profile Avatar (Alex Johnson)',
        rect: { x: 0.16, y: 0.11, width: 0.10, height: 0.055 },
        selected: true,
      },
      {
        id: 'priv-amt-1',
        category: 'Amount',
        label: 'Balance ($4,285.50)',
        rect: { x: 0.255, y: 0.138, width: 0.16, height: 0.024 },
        selected: true,
      },
      {
        id: 'priv-amt-2',
        category: 'Amount',
        label: 'Airbnb Charge (- $715.00)',
        rect: { x: 0.67, y: 0.75, width: 0.17, height: 0.03 },
        selected: false,
      },
    ],
  },
  {
    id: 'museum-photo',
    label: 'Museum Courtyard',
    imageUrl: '/src/assets/images/sample_architecture_detail_1798300820904.jpg',
    defaultAnnotations: [
      {
        id: 'demo-spot-1',
        tool: 'spotlight',
        start: { x: 0.56, y: 0.56 },
        end: { x: 0.85, y: 0.68 },
        points: [],
        color: '#FFFFFF',
        strokeWidth: 4,
        nibStyle: 'round',
        opacity: 1,
        text: '',
        stepNumber: 1,
        magnification: 2.2,
      },
    ],
    privacyCandidates: [
      {
        id: 'priv-visitor-1',
        category: 'Face',
        label: 'Courtyard Visitor #1',
        rect: { x: 0.54, y: 0.62, width: 0.07, height: 0.05 },
        selected: true,
      },
      {
        id: 'priv-sign-1',
        category: 'Signage',
        label: 'Museum Entrance Sign',
        rect: { x: 0.59, y: 0.585, width: 0.23, height: 0.06 },
        selected: false,
      },
    ],
  },
  {
    id: 'dot-grid',
    label: 'Dot Grid Board',
    imageUrl: null,
    defaultAnnotations: [
      {
        id: 'demo-box-1',
        tool: 'roundedRect',
        start: { x: 0.15, y: 0.22 },
        end: { x: 0.85, y: 0.42 },
        points: [],
        color: '#0A84FF',
        strokeWidth: 4,
        nibStyle: 'round',
        opacity: 1,
        text: '',
        stepNumber: 1,
        magnification: 2.2,
      },
      {
        id: 'demo-text-1',
        tool: 'text',
        start: { x: 0.5, y: 0.32 },
        end: { x: 0.5, y: 0.32 },
        points: [],
        color: '#FFFFFF',
        strokeWidth: 4,
        nibStyle: 'round',
        opacity: 1,
        text: 'Hero Layout Area',
        stepNumber: 1,
        magnification: 2.2,
      },
    ],
    privacyCandidates: [],
  },
];

const TOOL_GROUPS: {
  id: ToolGroup;
  label: string;
  icon: typeof PenTool;
  tools: { id: AnnotationTool; label: string; icon: typeof PenTool }[];
}[] = [
  {
    id: 'draw',
    label: 'Draw',
    icon: PenTool,
    tools: [
      { id: 'pen', label: 'Pen', icon: PenTool },
      { id: 'highlighter', label: 'Marker', icon: Highlighter },
      { id: 'arrow', label: 'Arrow', icon: ArrowUpRight },
      { id: 'line', label: 'Line', icon: Minus },
    ],
  },
  {
    id: 'shapes',
    label: 'Shapes',
    icon: Square,
    tools: [
      { id: 'rectangle', label: 'Box', icon: Square },
      { id: 'roundedRect', label: 'Card', icon: Layers },
      { id: 'circle', label: 'Oval', icon: Circle },
      { id: 'text', label: 'Text', icon: Type },
      { id: 'stepBadge', label: 'Steps', icon: Plus },
    ],
  },
  {
    id: 'focus',
    label: 'Focus',
    icon: Focus,
    tools: [
      { id: 'spotlight', label: 'Focus', icon: Focus },
      { id: 'magnifier', label: 'Zoom', icon: ZoomIn },
      { id: 'pixelate', label: 'Mosaic', icon: Grid3X3 },
      { id: 'blur', label: 'Blur', icon: Droplet },
    ],
  },
  {
    id: 'edit',
    label: 'Edit',
    icon: SlidersHorizontal,
    tools: [{ id: 'select', label: 'Select', icon: MousePointer }],
  },
];

const RULER_HALF_THICKNESS_PX = 20;
const CANVAS_W = 340;
const CANVAS_H = 505;

interface IosSimulatorProps {
  onRegisterExporter: (exporter: () => void) => void;
}

export function IosSimulator({ onRegisterExporter }: IosSimulatorProps) {
  const [deviceModel, setDeviceModel] = useState<DeviceFrameModel>('iphone11promax');
  const [activeSceneId, setActiveSceneId] = useState<string>(SAMPLE_SCENES[0].id);
  const [customImageUrl, setCustomImageUrl] = useState<string | null>(null);

  const [annotations, setAnnotations] = useState<WebAnnotation[]>(SAMPLE_SCENES[0].defaultAnnotations);
  const [undoStack, setUndoStack] = useState<WebAnnotation[][]>([]);
  const [redoStack, setRedoStack] = useState<WebAnnotation[][]>([]);

  const [activeGroup, setActiveGroup] = useState<ToolGroup>('draw');
  const [activeTool, setActiveTool] = useState<AnnotationTool>('pen');
  const [activeColor, setActiveColor] = useState<string>('#FF2D55');
  const [strokeWidth, setStrokeWidth] = useState<number>(6.5);
  const [nibStyle, setNibStyle] = useState<PenNibStyle>('round');
  const [strokeOpacity, setStrokeOpacity] = useState<number>(1.0);
  const [smartSnap, setSmartSnap] = useState<boolean>(true);
  const [loupeEnabled, setLoupeEnabled] = useState<boolean>(false);
  const [loupeZoom, setLoupeZoom] = useState<number>(2.5);
  const [showSelectionBox, setShowSelectionBox] = useState<boolean>(false);
  const [showMenuBars, setShowMenuBars] = useState<boolean>(true);
  const [canvasZoom, setCanvasZoom] = useState<number>(1.0);
  const [panOffset, setPanOffset] = useState<{ x: number; y: number }>({ x: 0, y: 0 });
  const [isPanMode, setIsPanMode] = useState<boolean>(false);
  const [arrowHeadScale, setArrowHeadScale] = useState<number>(1.0);
  const [ruler, setRuler] = useState<RulerConfig>({
    visible: false,
    center: { x: 0.5, y: 0.5 },
    angleDeg: 0,
  });

  const [nextStep, setNextStep] = useState<number>(2);
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [showStyleDrawer, setShowStyleDrawer] = useState<boolean>(false);

  const [draft, setDraft] = useState<WebAnnotation | null>(null);
  const [loupePoint, setLoupePoint] = useState<NormPoint | null>(null);
  const [toast, setToast] = useState<string | null>(null);

  const [showPrivacyModal, setShowPrivacyModal] = useState<boolean>(false);
  const [privacyItems, setPrivacyItems] = useState<PrivacyCandidate[]>(SAMPLE_SCENES[0].privacyCandidates);

  const [pendingTextPoint, setPendingTextPoint] = useState<NormPoint | null>(null);
  const [textDraft, setTextDraft] = useState<string>('');

  const canvasRef = useRef<HTMLCanvasElement | null>(null);
  const loupeCanvasRef = useRef<HTMLCanvasElement | null>(null);
  const bgImageRef = useRef<HTMLImageElement | null>(null);
  const [bgLoadedVersion, setBgLoadedVersion] = useState<number>(0);
  const [naturalDims, setNaturalDims] = useState<{ width: number; height: number } | null>(null);
  const [originalFileMeta, setOriginalFileMeta] = useState<{
    bytes: number;
    mimeType: string;
    name: string;
  } | null>(null);

  const dragStartRef = useRef<NormPoint | null>(null);
  const dragPrevRef = useRef<NormPoint | null>(null);
  const draggingSelectionRef = useRef<boolean>(false);
  const panStartRef = useRef<{ x: number; y: number; originX: number; originY: number } | null>(null);
  const isPanningRef = useRef<boolean>(false);
  const activePointersRef = useRef<Map<number, { x: number; y: number }>>(new Map());
  const pinchStartRef = useRef<{ dist: number; zoom: number } | null>(null);
  const activeHandleRef = useRef<
    'move' | 'startPoint' | 'endPoint' | 'topLeft' | 'topRight' | 'bottomLeft' | 'bottomRight' | null
  >(null);
  const transformOriginRef = useRef<{ item: WebAnnotation; startDist: number } | null>(null);
  const rulerSideRef = useRef<number | null>(null);
  const rulerDragRef = useRef<{ startClientX: number; startClientY: number; origCenter: NormPoint } | null>(null);
  const fileInputRef = useRef<HTMLInputElement | null>(null);

  const activeScene = useMemo(
    () => SAMPLE_SCENES.find((s) => s.id === activeSceneId) ?? SAMPLE_SCENES[0],
    [activeSceneId]
  );

  const activeGroupSpec = useMemo(
    () => TOOL_GROUPS.find((g) => g.id === activeGroup) ?? TOOL_GROUPS[0],
    [activeGroup]
  );

  const activeImageUrl = customImageUrl ?? activeScene.imageUrl;

  const showToast = useCallback((msg: string) => {
    setToast(msg);
    window.setTimeout(() => {
      setToast((prev) => (prev === msg ? null : prev));
    }, 2200);
  }, []);

  useEffect(() => {
    if (!activeImageUrl) {
      bgImageRef.current = null;
      setNaturalDims(null);
      setBgLoadedVersion((v) => v + 1);
      return;
    }
    const img = new Image();
    img.crossOrigin = 'anonymous';
    img.onload = () => {
      bgImageRef.current = img;
      setNaturalDims({ width: img.naturalWidth, height: img.naturalHeight });
      setBgLoadedVersion((v) => v + 1);
    };
    img.onerror = () => {
      bgImageRef.current = null;
      setNaturalDims(null);
      setBgLoadedVersion((v) => v + 1);
    };
    img.src = activeImageUrl;
  }, [activeImageUrl]);

  const handleSelectScene = (scene: SampleScene) => {
    setCustomImageUrl(null);
    setOriginalFileMeta(null);
    setActiveSceneId(scene.id);
    setAnnotations(scene.defaultAnnotations);
    setUndoStack([]);
    setRedoStack([]);
    setSelectedId(null);
    setPrivacyItems(scene.privacyCandidates);
    const maxStep = scene.defaultAnnotations
      .filter((a) => a.tool === 'stepBadge')
      .reduce((acc, a) => Math.max(acc, a.stepNumber), 0);
    setNextStep(maxStep + 1);
  };

  const pushUndo = useCallback((current: WebAnnotation[]) => {
    setUndoStack((prev) => [...prev.slice(-24), current]);
    setRedoStack([]);
  }, []);

  const handleUndo = () => {
    if (undoStack.length === 0) return;
    const prev = undoStack[undoStack.length - 1];
    setRedoStack((r) => [...r, annotations]);
    setUndoStack((u) => u.slice(0, -1));
    setAnnotations(prev);
    setSelectedId(null);
  };

  const handleRedo = () => {
    if (redoStack.length === 0) return;
    const next = redoStack[redoStack.length - 1];
    setUndoStack((u) => [...u, annotations]);
    setRedoStack((r) => r.slice(0, -1));
    setAnnotations(next);
    setSelectedId(null);
  };

  const handleExportPng = useCallback(async () => {
    const bgImg = bgImageRef.current;
    const exportW = bgImg && bgImg.complete && bgImg.naturalWidth > 0 ? bgImg.naturalWidth : 1242;
    const exportH = bgImg && bgImg.complete && bgImg.naturalHeight > 0 ? bgImg.naturalHeight : 2208;

    const exportCanvas = document.createElement('canvas');
    exportCanvas.width = exportW;
    exportCanvas.height = exportH;
    const ctx = exportCanvas.getContext('2d');
    if (!ctx) return;

    renderSceneComposition(ctx, exportW, exportH, bgImg, annotations, null, false);

    const targetMime =
      originalFileMeta?.mimeType &&
      (originalFileMeta.mimeType === 'image/jpeg' ||
        originalFileMeta.mimeType === 'image/png' ||
        originalFileMeta.mimeType === 'image/webp')
        ? originalFileMeta.mimeType
        : 'image/jpeg';

    const ext = targetMime === 'image/png' ? 'png' : targetMime === 'image/webp' ? 'webp' : 'jpg';
    const blob = await encodeCanvasMatchingSize(
      exportCanvas,
      targetMime,
      originalFileMeta?.bytes ?? null
    );

    if (!blob) return;
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    const baseName = originalFileMeta?.name?.replace(/\.[^/.]+$/, '') || `snapmark-${deviceModel}`;
    link.download = `${baseName}-marked.${ext}`;
    link.href = url;
    link.click();
    window.setTimeout(() => URL.revokeObjectURL(url), 4000);

    const sizeKB = Math.max(1, Math.round(blob.size / 1024));
    showToast(`Saved ${exportW}×${exportH} · ${sizeKB} KB`);
  }, [annotations, deviceModel, originalFileMeta, showToast]);

  useEffect(() => {
    onRegisterExporter(handleExportPng);
  }, [handleExportPng, onRegisterExporter]);

  // Render full canvas composition
  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;
    const { width, height } = canvas;

    const items = draft ? [...annotations, draft] : annotations;
    renderSceneComposition(ctx, width, height, bgImageRef.current, items, showSelectionBox ? selectedId : null, true);

    if (loupePoint && loupeCanvasRef.current) {
      const lCtx = loupeCanvasRef.current.getContext('2d');
      if (lCtx) {
        const lSize = loupeCanvasRef.current.width;
        const zoom = loupeZoom;
        const srcSize = lSize / zoom;
        const sx = Math.max(0, Math.min(width - srcSize, loupePoint.x * width - srcSize * 0.5));
        const sy = Math.max(0, Math.min(height - srcSize, loupePoint.y * height - srcSize * 0.5));
        lCtx.clearRect(0, 0, lSize, lSize);
        lCtx.drawImage(canvas, sx, sy, srcSize, srcSize, 0, 0, lSize, lSize);

        // Live nib tip preview dot at center
        lCtx.save();
        lCtx.globalAlpha = strokeOpacity;
        lCtx.fillStyle = activeColor;
        lCtx.beginPath();
        lCtx.arc(lSize * 0.5, lSize * 0.5, Math.max(3, Math.min(12, strokeWidth * 0.7)), 0, Math.PI * 2);
        lCtx.fill();
        lCtx.strokeStyle = 'rgba(255,255,255,0.9)';
        lCtx.lineWidth = 1;
        lCtx.stroke();
        lCtx.restore();

        // Crosshair reticle
        lCtx.strokeStyle = 'rgba(255, 255, 255, 0.85)';
        lCtx.lineWidth = 1.2;
        lCtx.beginPath();
        lCtx.moveTo(lSize * 0.5 - 14, lSize * 0.5);
        lCtx.lineTo(lSize * 0.5 + 14, lSize * 0.5);
        lCtx.moveTo(lSize * 0.5, lSize * 0.5 - 14);
        lCtx.lineTo(lSize * 0.5, lSize * 0.5 + 14);
        lCtx.stroke();
      }
    }
  }, [annotations, draft, selectedId, showSelectionBox, bgLoadedVersion, loupePoint, loupeZoom, activeColor, strokeWidth, strokeOpacity]);

  const clampWebPan = (x: number, y: number, zoom: number) => {
    if (zoom <= 1.02) return { x: 0, y: 0 };
    const maxX = Math.max(0, (360 * (zoom - 1)) * 0.5) + 40;
    const maxY = Math.max(0, (700 * (zoom - 1)) * 0.5) + 90;
    return {
      x: Math.min(maxX, Math.max(-maxX, x)),
      y: Math.min(maxY, Math.max(-maxY, y)),
    };
  };

  const applyCanvasZoom = (nextRaw: number) => {
    const next = Math.min(5, Math.max(1, nextRaw));
    const wasZoomed = canvasZoom > 1.05;
    setCanvasZoom(next);
    if (next <= 1.05) {
      setPanOffset({ x: 0, y: 0 });
      setIsPanMode(false);
    } else {
      setPanOffset((prev) => clampWebPan(prev.x, prev.y, next));
      if (!wasZoomed && !isPanMode) {
        setIsPanMode(true);
        showToast('Pan mode · 1 finger to move');
      }
    }
  };

  const toNormalized = (e: React.PointerEvent<HTMLCanvasElement>): NormPoint => {
    const rect = e.currentTarget.getBoundingClientRect();
    return {
      x: Math.max(0, Math.min(1, (e.clientX - rect.left) / rect.width)),
      y: Math.max(0, Math.min(1, (e.clientY - rect.top) / rect.height)),
    };
  };

  const supportsRulerSnap =
    activeTool === 'pen' || activeTool === 'highlighter' || activeTool === 'line' || activeTool === 'arrow';

  const handlePointerDown = (e: React.PointerEvent<HTMLCanvasElement>) => {
    e.currentTarget.setPointerCapture(e.pointerId);
    activePointersRef.current.set(e.pointerId, { x: e.clientX, y: e.clientY });

    // Two-finger pinch zoom detection
    if (activePointersRef.current.size === 2) {
      const pts = Array.from(activePointersRef.current.values());
      const dist = Math.hypot(pts[1].x - pts[0].x, pts[1].y - pts[0].y);
      pinchStartRef.current = { dist: Math.max(10, dist), zoom: canvasZoom };
      setDraft(null);
      setLoupePoint(null);
      isPanningRef.current = false;
      draggingSelectionRef.current = false;
      return;
    }

    // One-finger pan when zoomed in and pan mode is active
    if (canvasZoom > 1.02 && isPanMode) {
      isPanningRef.current = true;
      panStartRef.current = {
        x: e.clientX,
        y: e.clientY,
        originX: panOffset.x,
        originY: panOffset.y,
      };
      setLoupePoint(null);
      return;
    }

    let pt = toNormalized(e);
    dragStartRef.current = pt;
    dragPrevRef.current = pt;
    rulerSideRef.current = null;
    activeHandleRef.current = null;
    transformOriginRef.current = null;

    // Prioritize interactive handles / interior drag on the currently selected dashed box
    if (showSelectionBox && selectedId) {
      const sel = annotations.find((item) => item.id === selectedId);
      if (sel) {
        const hitHandle = hitTestSelectionHandle(sel, pt, CANVAS_W, CANVAS_H);
        if (hitHandle) {
          const b = getNormRect(sel);
          const cx = b.x + b.w * 0.5;
          const cy = b.y + b.h * 0.5;
          const startDist = Math.max(8, Math.hypot((pt.x - cx) * CANVAS_W, (pt.y - cy) * CANVAS_H));
          activeHandleRef.current = hitHandle;
          transformOriginRef.current = { item: sel, startDist };
          draggingSelectionRef.current = true;
          setLoupePoint(null);
          pushUndo(annotations);
          return;
        }
      }
    }

    if (activeTool === 'select') {
      const hit = [...annotations].reverse().find((item) => hitTestAnnotation(item, pt));
      if (hit) {
        setSelectedId(hit.id);
        activeHandleRef.current = 'move';
        transformOriginRef.current = { item: hit, startDist: 10 };
        draggingSelectionRef.current = true;
        setLoupePoint(null);
        pushUndo(annotations);
      } else {
        setSelectedId(null);
        draggingSelectionRef.current = false;
      }
      return;
    }

    if (activeTool === 'stepBadge') {
      if (loupeEnabled) setLoupePoint(pt);
      setDraft({
        id: `draft-${Date.now()}`,
        tool: 'stepBadge',
        start: pt,
        end: pt,
        points: [],
        color: activeColor,
        strokeWidth,
        nibStyle,
        opacity: strokeOpacity,
        text: '',
        stepNumber: nextStep,
        magnification: 2.2,
      });
      return;
    }

    if (activeTool === 'text') {
      setPendingTextPoint(pt);
      setTextDraft('');
      return;
    }

    if (ruler.visible && supportsRulerSnap) {
      const projected = projectPointOntoRuler(pt, ruler);
      pt = projected.point;
      rulerSideRef.current = projected.side;
      dragStartRef.current = pt;
    }

    setSelectedId(null);
    if (loupeEnabled) setLoupePoint(pt);

    const newDraft: WebAnnotation = {
      id: `draft-${Date.now()}`,
      tool: activeTool,
      start: pt,
      end: activeTool === 'magnifier' ? { x: pt.x + 0.14, y: pt.y } : pt,
      points: activeTool === 'pen' || activeTool === 'highlighter' ? [pt] : [],
      color: activeColor,
      strokeWidth,
      nibStyle,
      opacity: strokeOpacity,
      text: '',
      stepNumber: nextStep,
      magnification: 2.2,
      arrowHeadScale,
    };
    setDraft(newDraft);
  };

  const handlePointerMove = (e: React.PointerEvent<HTMLCanvasElement>) => {
    if (activePointersRef.current.has(e.pointerId)) {
      activePointersRef.current.set(e.pointerId, { x: e.clientX, y: e.clientY });
    }

    // Active 2-finger pinch zoom
    if (activePointersRef.current.size >= 2 && pinchStartRef.current) {
      const pts = Array.from(activePointersRef.current.values());
      const dist = Math.hypot(pts[1].x - pts[0].x, pts[1].y - pts[0].y);
      const next = pinchStartRef.current.zoom * (dist / pinchStartRef.current.dist);
      applyCanvasZoom(next);
      return;
    }

    // Active 1-finger pan while zoomed in
    if (isPanningRef.current && panStartRef.current) {
      const nextX = panStartRef.current.originX + (e.clientX - panStartRef.current.x);
      const nextY = panStartRef.current.originY + (e.clientY - panStartRef.current.y);
      setPanOffset(clampWebPan(nextX, nextY, canvasZoom));
      return;
    }

    let pt = toNormalized(e);

    if (
      draggingSelectionRef.current &&
      activeHandleRef.current &&
      transformOriginRef.current &&
      selectedId &&
      dragStartRef.current
    ) {
      const handle = activeHandleRef.current;
      const { item: origin, startDist } = transformOriginRef.current;
      const dx = pt.x - dragStartRef.current.x;
      const dy = pt.y - dragStartRef.current.y;

      let nextItem: WebAnnotation = origin;
      setLoupePoint(null);
      if (handle === 'move') {
        nextItem = {
          ...origin,
          start: { x: origin.start.x + dx, y: origin.start.y + dy },
          end: { x: origin.end.x + dx, y: origin.end.y + dy },
          points: origin.points.map((p) => ({ x: p.x + dx, y: p.y + dy })),
        };
      } else if (handle === 'startPoint') {
        const target =
          (origin.tool === 'arrow' || origin.tool === 'line') && smartSnap
            ? snapNormPoint(origin.end, pt, CANVAS_W / CANVAS_H)
            : pt;
        nextItem = { ...origin, start: target };
      } else if (handle === 'endPoint') {
        const target =
          (origin.tool === 'arrow' || origin.tool === 'line') && smartSnap
            ? snapNormPoint(origin.start, pt, CANVAS_W / CANVAS_H)
            : pt;
        nextItem = { ...origin, end: target };
      } else {
        if (
          origin.tool === 'arrow' ||
          origin.tool === 'line' ||
          origin.tool === 'pen' ||
          origin.tool === 'highlighter' ||
          origin.tool === 'stepBadge' ||
          origin.tool === 'text' ||
          origin.tool === 'magnifier'
        ) {
          const b = getNormRect(origin);
          const cx = origin.tool === 'arrow' || origin.tool === 'line' ? (origin.start.x + origin.end.x) * 0.5 : b.x + b.w * 0.5;
          const cy = origin.tool === 'arrow' || origin.tool === 'line' ? (origin.start.y + origin.end.y) * 0.5 : b.y + b.h * 0.5;
          const currDist = Math.hypot((pt.x - cx) * CANVAS_W, (pt.y - cy) * CANVAS_H);
          const ratio = Math.max(0.35, Math.min(3.0, currDist / Math.max(8, startDist)));
          const scalePt = (p: NormPoint): NormPoint => ({
            x: Math.min(1, Math.max(0, cx + (p.x - cx) * ratio)),
            y: Math.min(1, Math.max(0, cy + (p.y - cy) * ratio)),
          });
          nextItem = {
            ...origin,
            start: scalePt(origin.start),
            end: scalePt(origin.end),
            points: origin.points.map(scalePt),
            strokeWidth: Math.max(2, Math.min(28, origin.strokeWidth * ratio)),
          };
        } else {
          const b = getNormRect(origin);
          const anchor =
            handle === 'topLeft'
              ? { x: b.x + b.w, y: b.y + b.h }
              : handle === 'topRight'
                ? { x: b.x, y: b.y + b.h }
                : handle === 'bottomLeft'
                  ? { x: b.x + b.w, y: b.y }
                  : { x: b.x, y: b.y };
          const minX = Math.min(anchor.x, pt.x);
          const minY = Math.min(anchor.y, pt.y);
          const maxX = Math.max(anchor.x, pt.x);
          const maxY = Math.max(anchor.y, pt.y);
          nextItem = {
            ...origin,
            start: { x: minX, y: minY },
            end: { x: Math.max(minX + 0.03, maxX), y: Math.max(minY + 0.03, maxY) },
          };
        }
      }

      setAnnotations((prev) => prev.map((item) => (item.id === selectedId ? nextItem : item)));
      return;
    }

    if (!draft) return;

    if (draft.tool === 'stepBadge') {
      if (loupeEnabled) setLoupePoint(pt);
      setDraft((prev) => (prev ? { ...prev, start: pt, end: pt } : null));
      return;
    }

    const draftSupportsRuler =
      draft.tool === 'pen' || draft.tool === 'highlighter' || draft.tool === 'line' || draft.tool === 'arrow';

    if (ruler.visible && draftSupportsRuler) {
      const projected = projectPointOntoRuler(pt, ruler, rulerSideRef.current ?? undefined);
      pt = projected.point;
      if (loupeEnabled) setLoupePoint(pt);
      setDraft((prev) => {
        if (!prev) return null;
        if (prev.tool === 'pen' || prev.tool === 'highlighter') {
          const first = prev.points[0] ?? prev.start;
          return { ...prev, points: [first, pt], end: pt };
        }
        return { ...prev, end: pt };
      });
      return;
    }

    let nextEnd = pt;
    if ((draft.tool === 'arrow' || draft.tool === 'line') && smartSnap && dragStartRef.current) {
      nextEnd = snapNormPoint(dragStartRef.current, pt, CANVAS_W / CANVAS_H);
    }

    if (loupeEnabled) setLoupePoint(nextEnd);

    setDraft((prev) => {
      if (!prev) return null;
      if (prev.tool === 'pen' || prev.tool === 'highlighter') {
        return { ...prev, points: [...prev.points, pt], end: pt };
      }
      return { ...prev, end: nextEnd };
    });
  };

  const handlePointerUp = (e: React.PointerEvent<HTMLCanvasElement>) => {
    activePointersRef.current.delete(e.pointerId);
    if (activePointersRef.current.size < 2) {
      pinchStartRef.current = null;
    }
    if (isPanningRef.current) {
      isPanningRef.current = false;
      panStartRef.current = null;
      return;
    }

    setLoupePoint(null);
    draggingSelectionRef.current = false;
    activeHandleRef.current = null;
    transformOriginRef.current = null;
    dragStartRef.current = null;
    dragPrevRef.current = null;
    rulerSideRef.current = null;

    if (!draft) return;
    const finalized: WebAnnotation = { ...draft, id: `ann-${Date.now()}` };
    setDraft(null);

    if (finalized.tool === 'stepBadge') {
      pushUndo(annotations);
      setAnnotations((prev) => [...prev, finalized]);
      setNextStep((n) => n + 1);
      setSelectedId(finalized.id);
      return;
    }

    const r = getNormRect(finalized);
    const isTiny = r.w < 0.015 && r.h < 0.015 && finalized.points.length < 2;
    if (isTiny && finalized.tool !== 'magnifier') return;

    pushUndo(annotations);
    setAnnotations((prev) => [...prev, finalized]);
    setSelectedId(finalized.id);
  };

  const handleRulerPointerDown = (e: React.PointerEvent<HTMLDivElement>) => {
    e.stopPropagation();
    e.currentTarget.setPointerCapture(e.pointerId);
    rulerDragRef.current = {
      startClientX: e.clientX,
      startClientY: e.clientY,
      origCenter: ruler.center,
    };
  };

  const handleRulerPointerMove = (e: React.PointerEvent<HTMLDivElement>) => {
    if (!rulerDragRef.current) return;
    const dx = (e.clientX - rulerDragRef.current.startClientX) / CANVAS_W;
    const dy = (e.clientY - rulerDragRef.current.startClientY) / CANVAS_H;
    setRuler((prev) => ({
      ...prev,
      center: {
        x: Math.min(0.95, Math.max(0.05, rulerDragRef.current!.origCenter.x + dx)),
        y: Math.min(0.95, Math.max(0.05, rulerDragRef.current!.origCenter.y + dy)),
      },
    }));
  };

  const handleRulerPointerUp = () => {
    rulerDragRef.current = null;
  };

  const setSnappedRulerAngle = (rawDeg: number) => {
    const anchors = [-90, -45, 0, 45, 90];
    let finalDeg = rawDeg;
    for (const a of anchors) {
      if (Math.abs(rawDeg - a) <= 3) {
        finalDeg = a;
        break;
      }
    }
    setRuler((prev) => ({ ...prev, angleDeg: finalDeg }));
  };

  const handleApplyText = (e: React.FormEvent) => {
    e.preventDefault();
    if (!pendingTextPoint) return;
    const trimmed = textDraft.trim();
    if (trimmed) {
      pushUndo(annotations);
      const item: WebAnnotation = {
        id: `ann-${Date.now()}`,
        tool: 'text',
        start: pendingTextPoint,
        end: pendingTextPoint,
        points: [],
        color: activeColor,
        strokeWidth,
        nibStyle,
        opacity: strokeOpacity,
        text: trimmed,
        stepNumber: nextStep,
        magnification: 2.2,
      };
      setAnnotations((prev) => [...prev, item]);
      setSelectedId(item.id);
    }
    setPendingTextPoint(null);
    setTextDraft('');
  };

  const handleApplyPrivacyBlurs = () => {
    const enabled = privacyItems.filter((p) => p.selected);
    if (enabled.length === 0) {
      setShowPrivacyModal(false);
      return;
    }
    pushUndo(annotations);
    const blurs: WebAnnotation[] = enabled.map((item, idx) => ({
      id: `priv-${Date.now()}-${idx}`,
      tool: 'pixelate',
      start: { x: item.rect.x, y: item.rect.y },
      end: { x: item.rect.x + item.rect.width, y: item.rect.y + item.rect.height },
      points: [],
      color: '#FF2D55',
      strokeWidth: 5,
      nibStyle: 'round',
      opacity: 1,
      text: '',
      stepNumber: 1,
      magnification: 2.2,
    }));
    setAnnotations((prev) => [...prev, ...blurs]);
    setShowPrivacyModal(false);
    showToast(`Redacted ${blurs.length} region(s)`);
  };

  const handleUploadImage = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    const url = URL.createObjectURL(file);
    setCustomImageUrl(url);
    setOriginalFileMeta({
      bytes: file.size,
      mimeType: file.type || 'image/jpeg',
      name: file.name,
    });
    setAnnotations([]);
    setUndoStack([]);
    setRedoStack([]);
    setPrivacyItems([]);
    showToast(`Loaded ${file.name}`);
  };

  const deleteSelected = () => {
    if (!selectedId) return;
    pushUndo(annotations);
    setAnnotations((prev) => prev.filter((a) => a.id !== selectedId));
    setSelectedId(null);
  };

  const deviceWidthClass =
    deviceModel === 'iphone11promax'
      ? 'w-[362px]'
      : deviceModel === 'iphone15promax'
        ? 'w-[372px]'
        : 'w-[382px]';

  return (
    <section className="mx-auto max-w-6xl px-6 py-8">
      <div className="grid grid-cols-1 items-start gap-10 lg:grid-cols-12">
        {/* Left/Center: Authentic iPhone Pro Max Frame */}
        <div className="flex flex-col items-center lg:col-span-7">
          <div
            className={`relative ${deviceWidthClass} rounded-[48px] border-[8px] border-slate-900 bg-slate-950 p-2.5 shadow-2xl transition-all`}
          >
            {/* Hardware Notch (11 Pro Max) vs Dynamic Island (14-16 Pro Max) */}
            {deviceModel === 'iphone11promax' ? (
              <div className="pointer-events-none absolute left-1/2 top-2.5 z-30 h-6 w-36 -translate-x-1/2 rounded-b-2xl bg-slate-950" />
            ) : (
              <div className="pointer-events-none absolute left-1/2 top-4 z-30 h-6 w-24 -translate-x-1/2 rounded-full bg-slate-950" />
            )}

            {/* Inner Screen */}
            <div className="relative flex h-[736px] flex-col overflow-hidden rounded-[38px] bg-slate-950 text-white">
              {/* Top App Bar inside iPhone */}
              <div
                className={`absolute inset-x-0 top-0 z-20 flex items-center justify-between gap-1.5 bg-gradient-to-b from-slate-950 via-slate-950/90 to-transparent px-3 pt-9 pb-3 transition-all duration-200 ${
                  showMenuBars
                    ? 'translate-y-0 opacity-100'
                    : 'pointer-events-none -translate-y-full opacity-0'
                }`}
              >
                <div className="flex h-8 items-center overflow-hidden rounded-[10px] border border-white/12 bg-slate-900/85 backdrop-blur">
                  <button
                    type="button"
                    onClick={handleUndo}
                    disabled={undoStack.length === 0}
                    aria-label="Undo"
                    className="flex h-8 w-8 items-center justify-center text-white transition-opacity hover:bg-white/10 disabled:opacity-30"
                  >
                    <Undo2 className="h-3.5 w-3.5" />
                  </button>
                  <div className="h-4 w-px bg-white/15" />
                  <button
                    type="button"
                    onClick={handleRedo}
                    disabled={redoStack.length === 0}
                    aria-label="Redo"
                    className="flex h-8 w-8 items-center justify-center text-white transition-opacity hover:bg-white/10 disabled:opacity-30"
                  >
                    <Redo2 className="h-3.5 w-3.5" />
                  </button>
                </div>

                <div className="flex items-center gap-1">
                  <button
                    type="button"
                    onClick={() => {
                      setShowSelectionBox((prev) => {
                        const next = !prev;
                        showToast(next ? 'Selection Box ON' : 'Selection Box OFF');
                        return next;
                      });
                    }}
                    aria-label={showSelectionBox ? 'Hide dashed selection box' : 'Show dashed selection box'}
                    title={showSelectionBox ? 'Selection Box ON' : 'Selection Box OFF'}
                    className={`relative flex h-8 w-8 items-center justify-center rounded-[10px] border backdrop-blur transition-colors ${
                      showSelectionBox
                        ? 'border-white/20 bg-rose-600 text-white'
                        : 'border-white/12 bg-slate-900/85 text-slate-300'
                    }`}
                  >
                    <Square className="h-3.5 w-3.5 stroke-[2.2]" strokeDasharray="3 2" />
                    {!showSelectionBox && (
                      <span className="pointer-events-none absolute left-1/2 top-1/2 h-[1.5px] w-4 -translate-x-1/2 -translate-y-1/2 -rotate-45 rounded bg-slate-200" />
                    )}
                  </button>
                  <button
                    type="button"
                    onClick={() => {
                      setLoupeEnabled((v) => !v);
                      showToast(!loupeEnabled ? 'Touch Loupe ON' : 'Touch Loupe OFF');
                    }}
                    aria-label="Toggle Touch Loupe"
                    title={loupeEnabled ? 'Loupe ON' : 'Loupe OFF'}
                    className={`relative flex h-8 w-8 items-center justify-center rounded-[10px] border backdrop-blur transition-colors ${
                      loupeEnabled
                        ? 'border-white/20 bg-rose-600 text-white'
                        : 'border-white/12 bg-slate-900/85 text-slate-300'
                    }`}
                  >
                    <ZoomIn className="h-3.5 w-3.5" />
                    {!loupeEnabled && (
                      <span className="pointer-events-none absolute left-1/2 top-1/2 h-[1.5px] w-4 -translate-x-1/2 -translate-y-1/2 -rotate-45 rounded bg-slate-200" />
                    )}
                  </button>
                  <button
                    type="button"
                    onClick={() => setShowPrivacyModal(true)}
                    className="inline-flex h-8 w-[72px] items-center justify-center gap-1 rounded-[10px] border border-white/12 bg-slate-900/85 text-[11px] font-semibold text-white backdrop-blur transition-colors hover:bg-slate-800 whitespace-nowrap"
                  >
                    <EyeOff className="h-3.5 w-3.5 shrink-0 text-white/90" />
                    <span>Redact</span>
                  </button>
                  <button
                    type="button"
                    onClick={handleExportPng}
                    className="inline-flex h-8 w-[72px] items-center justify-center gap-1 rounded-[10px] border border-white/20 bg-rose-600 text-[11px] font-semibold text-white transition-colors hover:bg-rose-500 whitespace-nowrap"
                  >
                    <Download className="h-3.5 w-3.5 shrink-0" />
                    <span>Export</span>
                  </button>
                </div>
              </div>

              {/* Drawing Canvas Viewport */}
              <div
                className="relative flex-1 overflow-hidden bg-slate-950"
                onWheel={(e) => {
                  e.preventDefault();
                  const delta = -e.deltaY * 0.002;
                  applyCanvasZoom(canvasZoom + delta);
                }}
              >
                <div
                  className="flex h-full w-full items-center justify-center"
                  style={{
                    transform: `translate(${panOffset.x}px, ${panOffset.y}px) scale(${canvasZoom})`,
                    transformOrigin: 'center center',
                  }}
                >
                  <canvas
                    ref={canvasRef}
                    width={CANVAS_W}
                    height={CANVAS_H}
                    onPointerDown={handlePointerDown}
                    onPointerMove={handlePointerMove}
                    onPointerUp={handlePointerUp}
                    onPointerCancel={handlePointerUp}
                    className={`h-full w-full touch-none object-contain ${
                      canvasZoom > 1.02 && isPanMode
                        ? 'cursor-grab active:cursor-grabbing'
                        : 'cursor-crosshair'
                    }`}
                  />
                </div>

                {/* Interactive Straightedge Ruler Overlay */}
                {ruler.visible && (
                  <div
                    onPointerDown={handleRulerPointerDown}
                    onPointerMove={handleRulerPointerMove}
                    onPointerUp={handleRulerPointerUp}
                    title="Drag to move ruler"
                    className="absolute z-20 flex cursor-grab items-center justify-center rounded-lg border border-white/75 bg-white/20 shadow-lg backdrop-blur-sm active:cursor-grabbing"
                    style={{
                      width: '480px',
                      height: `${RULER_HALF_THICKNESS_PX * 2}px`,
                      left: `${ruler.center.x * 100}%`,
                      top: `${ruler.center.y * 100}%`,
                      transform: `translate(-50%, -50%) rotate(${ruler.angleDeg}deg)`,
                      backgroundImage:
                        'repeating-linear-gradient(to right, rgba(255,255,255,0.75) 0 1px, transparent 1px 10px)',
                      backgroundSize: '100% 8px',
                      backgroundRepeat: 'no-repeat',
                      backgroundPosition: 'top left',
                    }}
                  >
                    <div className="flex items-center gap-1.5 rounded-full bg-rose-600/95 px-2.5 py-0.5 font-mono text-[11px] font-bold text-white shadow">
                      <Ruler className="h-3 w-3" />
                      <span>{Math.round(ruler.angleDeg)}°</span>
                    </div>
                  </div>
                )}

                {/* Finger-Offset Precision Loupe */}
                {loupePoint && (
                  <div
                    className="pointer-events-none absolute z-30 h-28 w-28 overflow-hidden rounded-full border-2 border-white ring-1 ring-rose-500 shadow-2xl"
                    style={{
                      left: `${Math.min(228, Math.max(12, loupePoint.x * 332 - 56))}px`,
                      top: `${loupePoint.y * CANVAS_H < 135 ? loupePoint.y * CANVAS_H + 46 : loupePoint.y * CANVAS_H - 122}px`,
                    }}
                  >
                    <canvas ref={loupeCanvasRef} width={112} height={112} className="h-full w-full" />
                    <span className="absolute bottom-1 left-1/2 -translate-x-1/2 rounded-full bg-black/70 px-1.5 py-0.5 font-mono text-[9px] font-bold text-white">
                      {loupeZoom.toFixed(1)}×
                    </span>
                  </div>
                )}

                {/* Toast Feedback */}
                {toast && (
                  <div className="pointer-events-none absolute bottom-3 left-1/2 z-30 -translate-x-1/2 rounded-lg bg-slate-900/90 px-3 py-1.5 text-xs font-medium text-white shadow whitespace-nowrap">
                    {toast}
                  </div>
                )}

                {/* Inline Text Modal */}
                {pendingTextPoint && (
                  <div className="absolute inset-0 z-40 flex items-center justify-center bg-black/60 p-4 backdrop-blur-sm">
                    <form
                      onSubmit={handleApplyText}
                      className="w-full rounded-2xl border border-slate-700 bg-slate-900 p-4 shadow-xl"
                    >
                      <div className="text-sm font-semibold text-white">Add Callout Text</div>
                      <input
                        type="text"
                        autoFocus
                        value={textDraft}
                        onChange={(e) => setTextDraft(e.target.value)}
                        placeholder="e.g. Tap here to confirm"
                        className="mt-2.5 w-full rounded-lg border border-slate-700 bg-slate-950 px-3 py-2 text-sm text-white focus:border-rose-500 focus:outline-none"
                      />
                      <div className="mt-3 flex justify-end gap-2">
                        <button
                          type="button"
                          onClick={() => setPendingTextPoint(null)}
                          className="rounded-lg px-3 py-1.5 text-xs font-medium text-slate-300 hover:bg-slate-800"
                        >
                          Cancel
                        </button>
                        <button
                          type="submit"
                          className="rounded-lg bg-rose-600 px-3 py-1.5 text-xs font-semibold text-white hover:bg-rose-500"
                        >
                          Apply
                        </button>
                      </div>
                    </form>
                  </div>
                )}

                {/* Privacy Guard Sheet */}
                {showPrivacyModal && (
                  <div className="absolute inset-x-0 bottom-0 z-40 rounded-t-3xl border-t border-slate-700 bg-slate-900 p-4 shadow-2xl">
                    <div className="mx-auto mb-3 h-1 w-10 rounded-full bg-slate-700" />
                    <div className="flex items-center justify-between">
                      <div className="text-sm font-bold text-white">Smart Privacy Guard</div>
                      <button
                        type="button"
                        onClick={() => setShowPrivacyModal(false)}
                        className="text-xs text-slate-400 hover:text-white"
                      >
                        Close
                      </button>
                    </div>
                    <p className="mt-1 text-[11px] text-slate-400">
                      Simulated Apple Vision detections for this screenshot:
                    </p>
                    <div className="mt-3 max-h-44 space-y-2 overflow-y-auto">
                      {privacyItems.length === 0 ? (
                        <div className="rounded-xl bg-slate-950 p-3 text-center text-xs text-slate-400">
                          No sensitive faces or numbers found on this canvas.
                        </div>
                      ) : (
                        privacyItems.map((item) => (
                          <label
                            key={item.id}
                            className="flex cursor-pointer items-center justify-between rounded-xl bg-slate-950 px-3 py-2 text-xs"
                          >
                            <div>
                              <div className="font-semibold text-white">{item.category}</div>
                              <div className="text-slate-400">{item.label}</div>
                            </div>
                            <input
                              type="checkbox"
                              checked={item.selected}
                              onChange={() =>
                                setPrivacyItems((prev) =>
                                  prev.map((p) => (p.id === item.id ? { ...p, selected: !p.selected } : p))
                                )
                              }
                              className="h-4 w-4 accent-rose-600"
                            />
                          </label>
                        ))
                      )}
                    </div>
                    {privacyItems.length > 0 && (
                      <button
                        type="button"
                        onClick={handleApplyPrivacyBlurs}
                        className="mt-3 w-full rounded-xl bg-rose-600 py-2.5 text-xs font-semibold text-white hover:bg-rose-500"
                      >
                        Blur Selected Areas
                      </button>
                    )}
                  </div>
                )}
              </div>

              {/* Bottom Overlay Column: Floating Edge Controls + Thumb-Zone Dock */}
              <div className="pointer-events-none absolute inset-x-0 bottom-0 z-20 flex flex-col gap-1.5 px-2.5 pb-4">
                <div className="pointer-events-auto flex items-center justify-end gap-1.5">
                  {canvasZoom > 1.02 && (
                    <>
                      <button
                        type="button"
                        onClick={() => {
                          setIsPanMode((prev) => {
                            const next = !prev;
                            showToast(next ? 'Pan mode · 1 finger to move' : 'Draw mode');
                            return next;
                          });
                        }}
                        className={`inline-flex h-8 items-center gap-1 rounded-full border border-white/25 px-2.5 text-[11px] font-semibold text-white shadow-lg backdrop-blur transition-colors ${
                          isPanMode ? 'bg-rose-600' : 'bg-black/70 hover:bg-black/80'
                        }`}
                        aria-label={isPanMode ? 'Switch to draw mode' : 'Switch to pan mode'}
                      >
                        {isPanMode ? <Hand className="h-3.5 w-3.5" /> : <PenTool className="h-3.5 w-3.5" />}
                        <span>{isPanMode ? 'Move' : 'Draw'}</span>
                      </button>
                      <button
                        type="button"
                        onClick={() => {
                          setCanvasZoom(1);
                          setPanOffset({ x: 0, y: 0 });
                          setIsPanMode(false);
                        }}
                        className="inline-flex h-8 items-center rounded-full border border-white/25 bg-black/70 px-2.5 font-mono text-[11px] font-bold text-white shadow-lg backdrop-blur hover:bg-black/80"
                        aria-label="Reset zoom to 1x"
                        title="Reset zoom"
                      >
                        {canvasZoom.toFixed(1)}×
                      </button>
                    </>
                  )}
                  <button
                    type="button"
                    onClick={() => setShowMenuBars((v) => !v)}
                    className={`inline-flex h-8 items-center justify-center gap-1 rounded-full border border-white/25 bg-black/70 text-[11px] font-semibold text-white shadow-lg backdrop-blur transition-colors hover:bg-black/80 ${
                      showMenuBars ? 'w-8' : 'px-2.5'
                    }`}
                    aria-label={showMenuBars ? 'Hide top and bottom menus' : 'Show top and bottom menus'}
                    title={showMenuBars ? 'Hide menus' : 'Show menus'}
                  >
                    {showMenuBars ? (
                      <EyeOff className="h-3.5 w-3.5" />
                    ) : (
                      <>
                        <Eye className="h-3.5 w-3.5" />
                        <span>Menus</span>
                      </>
                    )}
                  </button>
                </div>

                {/* Scientific 4-Category Thumb-Zone Dock */}
                {showMenuBars && (
                <div className="pointer-events-auto space-y-1.5 pt-0.5">
                {ruler.visible && (
                  <div className="flex items-center gap-2 rounded-xl border border-white/10 bg-slate-900/95 px-2.5 py-1.5 backdrop-blur">
                    <Ruler className="h-3.5 w-3.5 shrink-0 text-rose-400" />
                    <input
                      type="range"
                      min={-90}
                      max={90}
                      value={ruler.angleDeg}
                      onChange={(e) => setSnappedRulerAngle(Number(e.target.value))}
                      className="h-1 flex-1 accent-rose-600"
                    />
                    {[0, 45, 90].map((deg) => (
                      <button
                        key={deg}
                        type="button"
                        onClick={() => setSnappedRulerAngle(deg)}
                        className={`rounded-md px-1.5 py-0.5 font-mono text-[10px] font-semibold ${
                          Math.abs(ruler.angleDeg - deg) < 1
                            ? 'bg-rose-600 text-white'
                            : 'bg-white/10 text-slate-300'
                        }`}
                      >
                        {deg}°
                      </button>
                    ))}
                  </div>
                )}

                {selectedId ? (
                  <div className="space-y-2 rounded-xl border border-white/12 bg-slate-900/95 px-2.5 py-2 backdrop-blur">
                    <div className="flex items-center justify-between gap-1.5">
                      <span className="truncate text-[11px] font-semibold text-slate-200">
                        {annotations.find((a) => a.id === selectedId)?.tool === 'arrow'
                          ? 'Arrow'
                          : annotations.find((a) => a.id === selectedId)?.tool === 'line'
                            ? 'Line'
                            : 'Selected'}
                      </span>
                      <div className="flex items-center gap-1">
                        {(annotations.find((a) => a.id === selectedId)?.tool === 'arrow' ||
                          annotations.find((a) => a.id === selectedId)?.tool === 'line') && (
                          <>
                            <button
                              type="button"
                              onClick={() => {
                                pushUndo(annotations);
                                setAnnotations((prev) =>
                                  prev.map((a) =>
                                    a.id === selectedId ? { ...a, start: a.end, end: a.start } : a
                                  )
                                );
                              }}
                              className="rounded-lg bg-white/10 p-1.5 text-slate-100 hover:bg-white/20"
                              aria-label="Flip direction"
                              title="Reverse arrow direction"
                            >
                              <ArrowLeftRight className="h-3.5 w-3.5" />
                            </button>
                            <button
                              type="button"
                              onClick={() => {
                                pushUndo(annotations);
                                setAnnotations((prev) =>
                                  prev.map((a) =>
                                    a.id === selectedId ? rotateWebAnnotation(a, -15, CANVAS_W, CANVAS_H) : a
                                  )
                                );
                              }}
                              className="rounded-lg bg-white/10 p-1.5 text-slate-100 hover:bg-white/20"
                              aria-label="Rotate left"
                              title="Rotate -15°"
                            >
                              <RotateCcw className="h-3.5 w-3.5" />
                            </button>
                            <button
                              type="button"
                              onClick={() => {
                                pushUndo(annotations);
                                setAnnotations((prev) =>
                                  prev.map((a) =>
                                    a.id === selectedId ? rotateWebAnnotation(a, 15, CANVAS_W, CANVAS_H) : a
                                  )
                                );
                              }}
                              className="rounded-lg bg-white/10 p-1.5 text-slate-100 hover:bg-white/20"
                              aria-label="Rotate right"
                              title="Rotate +15°"
                            >
                              <RotateCw className="h-3.5 w-3.5" />
                            </button>
                          </>
                        )}
                        <button
                          type="button"
                          onClick={() => {
                            pushUndo(annotations);
                            setAnnotations((prev) =>
                              prev.map((a) => (a.id === selectedId ? scaleWebAnnotation(a, 0.85) : a))
                            );
                          }}
                          className="rounded-lg bg-white/10 p-1.5 text-slate-100 hover:bg-white/20"
                          aria-label="Scale down"
                          title="Smaller"
                        >
                          <ZoomOut className="h-3.5 w-3.5" />
                        </button>
                        <button
                          type="button"
                          onClick={() => {
                            pushUndo(annotations);
                            setAnnotations((prev) =>
                              prev.map((a) => (a.id === selectedId ? scaleWebAnnotation(a, 1.18) : a))
                            );
                          }}
                          className="rounded-lg bg-white/10 p-1.5 text-slate-100 hover:bg-white/20"
                          aria-label="Scale up"
                          title="Larger"
                        >
                          <ZoomIn className="h-3.5 w-3.5" />
                        </button>
                        <button
                          type="button"
                          onClick={() => {
                            setShowSelectionBox((prev) => {
                              const next = !prev;
                              showToast(next ? 'Selection Box ON' : 'Selection Box OFF');
                              return next;
                            });
                          }}
                          className={`relative rounded-lg p-1.5 transition-colors ${
                            showSelectionBox ? 'bg-rose-600 text-white' : 'bg-white/10 text-slate-400 hover:bg-white/20'
                          }`}
                          aria-label={showSelectionBox ? 'Hide dashed selection box' : 'Show dashed selection box'}
                          title={showSelectionBox ? 'Selection Box ON' : 'Selection Box OFF'}
                        >
                          <Square className="h-3.5 w-3.5 stroke-[2.2]" strokeDasharray="3 2" />
                          {!showSelectionBox && (
                            <span className="pointer-events-none absolute left-1/2 top-1/2 h-[1.5px] w-4 -translate-x-1/2 -translate-y-1/2 -rotate-45 rounded bg-slate-200" />
                          )}
                        </button>
                        <div className="mx-0.5 h-4 w-px bg-white/15" />
                        <button
                          type="button"
                          onClick={() => {
                            const target = annotations.find((a) => a.id === selectedId);
                            if (!target) return;
                            pushUndo(annotations);
                            const copy: WebAnnotation = {
                              ...target,
                              id: `ann-${Date.now()}`,
                              start: { x: target.start.x + 0.04, y: target.start.y + 0.04 },
                              end: { x: target.end.x + 0.04, y: target.end.y + 0.04 },
                              points: target.points.map((p) => ({ x: p.x + 0.04, y: p.y + 0.04 })),
                            };
                            setAnnotations((prev) => [...prev, copy]);
                            setSelectedId(copy.id);
                          }}
                          className="rounded-lg bg-white/10 p-1.5 text-slate-100 hover:bg-white/20"
                          aria-label="Duplicate"
                        >
                          <Copy className="h-3.5 w-3.5" />
                        </button>
                        <button
                          type="button"
                          onClick={deleteSelected}
                          className="rounded-lg bg-rose-500/15 p-1.5 text-rose-400 hover:bg-rose-500/25"
                          aria-label="Delete"
                        >
                          <Trash2 className="h-3.5 w-3.5" />
                        </button>
                      </div>
                    </div>

                    {(() => {
                      const sel = annotations.find((a) => a.id === selectedId);
                      if (!sel || (sel.tool !== 'arrow' && sel.tool !== 'line')) return null;
                      return (
                        <div className="flex items-center gap-3 border-t border-white/10 pt-1.5">
                          <label className="flex flex-1 items-center gap-1.5">
                            <span className="text-[10px] font-semibold text-slate-300 whitespace-nowrap">Width</span>
                            <input
                              type="range"
                              min={2}
                              max={28}
                              step={0.5}
                              value={sel.strokeWidth}
                              onChange={(e) => {
                                const val = Number(e.target.value);
                                setStrokeWidth(val);
                                setAnnotations((prev) =>
                                  prev.map((a) => (a.id === selectedId ? { ...a, strokeWidth: val } : a))
                                );
                              }}
                              className="h-1 flex-1 accent-rose-600"
                            />
                          </label>
                          {sel.tool === 'arrow' && (
                            <label className="flex flex-1 items-center gap-1.5">
                              <span className="text-[10px] font-semibold text-slate-300 whitespace-nowrap">Head</span>
                              <input
                                type="range"
                                min={0.5}
                                max={2.0}
                                step={0.05}
                                value={sel.arrowHeadScale ?? 1.0}
                                onChange={(e) => {
                                  const val = Number(e.target.value);
                                  setArrowHeadScale(val);
                                  setAnnotations((prev) =>
                                    prev.map((a) => (a.id === selectedId ? { ...a, arrowHeadScale: val } : a))
                                  );
                                }}
                                className="h-1 flex-1 accent-rose-600"
                              />
                            </label>
                          )}
                        </div>
                      );
                    })()}
                  </div>
                ) : (
                  showStyleDrawer && (
                    <div className="space-y-2.5 rounded-2xl border border-white/10 bg-slate-900/95 p-3 backdrop-blur">
                      {/* Nib Tip Styles */}
                      <div className="grid grid-cols-5 gap-1">
                        {PEN_NIB_STYLES.map((nib) => (
                          <button
                            key={nib.id}
                            type="button"
                            onClick={() => setNibStyle(nib.id)}
                            className={`rounded-lg py-1.5 text-[10px] font-semibold transition-colors ${
                              nibStyle === nib.id
                                ? 'bg-rose-600 text-white'
                                : 'bg-white/10 text-slate-300 hover:bg-white/15'
                            }`}
                          >
                            {nib.label}
                          </button>
                        ))}
                      </div>

                      {/* Size Presets XS-XL */}
                      <div className="flex items-center gap-1.5">
                        {STROKE_SIZE_PRESETS.map((sz) => (
                          <button
                            key={sz.id}
                            type="button"
                            onClick={() => setStrokeWidth(sz.width)}
                            className={`h-7 w-7 rounded-md text-[10px] font-bold transition-colors ${
                              Math.abs(strokeWidth - sz.width) < 1.2
                                ? 'bg-rose-600 text-white'
                                : 'bg-white/10 text-slate-300'
                            }`}
                          >
                            {sz.label}
                          </button>
                        ))}
                        <input
                          type="range"
                          min={1.5}
                          max={18}
                          step={0.5}
                          value={strokeWidth}
                          onChange={(e) => setStrokeWidth(Number(e.target.value))}
                          className="ml-1 h-1 flex-1 accent-rose-600"
                        />
                      </div>

                      {/* Ink Opacity (Light - Bold) */}
                      <div className="flex items-center gap-2">
                        <span className="w-16 font-mono text-[10px] text-slate-300 tabular-nums">
                          Ink {Math.round(strokeOpacity * 100)}%
                        </span>
                        <input
                          type="range"
                          min={0.2}
                          max={1.0}
                          step={0.05}
                          value={strokeOpacity}
                          onChange={(e) => setStrokeOpacity(Number(e.target.value))}
                          className="h-1 flex-1 accent-rose-600"
                        />
                      </div>

                      {activeTool === 'arrow' && (
                        <div className="flex items-center gap-2">
                          <span className="w-16 font-mono text-[10px] text-slate-300 tabular-nums">
                            Head {Math.round(arrowHeadScale * 100)}%
                          </span>
                          <input
                            type="range"
                            min={0.5}
                            max={2.0}
                            step={0.05}
                            value={arrowHeadScale}
                            onChange={(e) => setArrowHeadScale(Number(e.target.value))}
                            className="h-1 flex-1 accent-rose-600"
                          />
                        </div>
                      )}

                      {/* Dashed Selection Box Switch */}
                      <div className="flex items-center justify-between pt-0.5">
                        <span className="text-[11px] font-semibold text-slate-200">Selection Box</span>
                        <button
                          type="button"
                          role="switch"
                          aria-checked={showSelectionBox}
                          onClick={() => {
                            setShowSelectionBox((prev) => {
                              const next = !prev;
                              showToast(next ? 'Selection Box ON' : 'Selection Box OFF');
                              return next;
                            });
                          }}
                          className={`relative h-5 w-9 rounded-full transition-colors ${
                            showSelectionBox ? 'bg-rose-600' : 'bg-white/20'
                          }`}
                        >
                          <span
                            className={`absolute top-0.5 h-4 w-4 rounded-full bg-white shadow transition-transform ${
                              showSelectionBox ? 'left-4.5' : 'left-0.5'
                            }`}
                          />
                        </button>
                      </div>

                      {/* Colors */}
                      <div className="flex items-center justify-between gap-1.5">
                        {COLOR_PRESETS.map((preset) => (
                          <button
                            key={preset.id}
                            type="button"
                            onClick={() => setActiveColor(preset.hex)}
                            aria-label={preset.name}
                            className={`h-6 w-6 rounded-full border-2 transition-transform ${
                              activeColor === preset.hex ? 'scale-110 border-white' : 'border-white/25'
                            }`}
                            style={{ backgroundColor: preset.hex }}
                          />
                        ))}
                      </div>
                    </div>
                  )
                )}

                {/* Organized 2-Row Thumb Dock */}
                <div className="space-y-1.5 rounded-2xl border border-white/10 bg-slate-900/90 p-2 backdrop-blur">
                  {/* Category Tabs + Ruler Toggle */}
                  <div className="flex items-center gap-1">
                    {TOOL_GROUPS.map((grp) => {
                      const GIcon = grp.icon;
                      const isGrpActive = activeGroup === grp.id;
                      return (
                        <button
                          key={grp.id}
                          type="button"
                          onClick={() => {
                            setActiveGroup(grp.id);
                            if (!grp.tools.some((t) => t.id === activeTool)) {
                              setActiveTool(grp.tools[0].id);
                            }
                            setSelectedId(null);
                          }}
                          className={`flex flex-1 items-center justify-center gap-1 rounded-lg py-1.5 text-[10px] font-semibold transition-colors whitespace-nowrap ${
                            isGrpActive ? 'bg-white/15 text-white' : 'text-slate-400 hover:text-white'
                          }`}
                        >
                          <GIcon className="h-3 w-3" />
                          <span>{grp.label}</span>
                        </button>
                      );
                    })}
                    <button
                      type="button"
                      onClick={() => {
                        setLoupeEnabled((prev) => {
                          const next = !prev;
                          if (!next) setLoupePoint(null);
                          showToast(next ? 'Loupe ON' : 'Loupe OFF');
                          return next;
                        });
                      }}
                      aria-label={loupeEnabled ? 'Turn off magnifying loupe' : 'Turn on magnifying loupe'}
                      title={loupeEnabled ? 'Loupe ON' : 'Loupe OFF'}
                      className={`relative flex h-7 w-8 shrink-0 items-center justify-center rounded-lg transition-colors ${
                        loupeEnabled ? 'bg-rose-600 text-white' : 'bg-white/10 text-slate-400 hover:text-white'
                      }`}
                    >
                      <ZoomIn className="h-3.5 w-3.5" />
                      {!loupeEnabled && (
                        <span className="pointer-events-none absolute h-[1.5px] w-4 -rotate-45 rounded bg-slate-200" />
                      )}
                    </button>
                    <button
                      type="button"
                      onClick={() => {
                        setRuler((prev) => ({ ...prev, visible: !prev.visible }));
                        showToast(!ruler.visible ? 'Ruler enabled' : 'Ruler hidden');
                      }}
                      aria-label="Toggle Ruler"
                      className={`flex h-7 w-8 shrink-0 items-center justify-center rounded-lg transition-colors ${
                        ruler.visible ? 'bg-rose-600 text-white' : 'bg-white/10 text-slate-300 hover:text-white'
                      }`}
                    >
                      <Ruler className="h-3.5 w-3.5" />
                    </button>
                  </div>

                  <div className="h-px bg-white/10" />

                  {/* Active Group Tools + Nib/Color Button */}
                  <div className="flex items-center gap-1.5">
                    <button
                      type="button"
                      onClick={() => setShowStyleDrawer((s) => !s)}
                      aria-label="Pen nib, size, opacity, and color"
                      className={`flex h-11 w-11 shrink-0 flex-col items-center justify-center rounded-xl transition-colors ${
                        showStyleDrawer ? 'bg-white/20' : 'bg-white/10'
                      }`}
                    >
                      <span
                        className="h-5 w-5 rounded-full border-2 border-white"
                        style={{ backgroundColor: activeColor, opacity: strokeOpacity }}
                      />
                      <span className="mt-0.5 font-mono text-[8px] font-semibold text-slate-300">
                        {strokeWidth}pt
                      </span>
                    </button>

                    <div className="grid flex-1 gap-1" style={{ gridTemplateColumns: `repeat(${activeGroupSpec.tools.length}, minmax(0, 1fr))` }}>
                      {activeGroupSpec.tools.map((tool) => {
                        const Icon = tool.icon;
                        const isActive = activeTool === tool.id;
                        return (
                          <button
                            key={tool.id}
                            type="button"
                            onClick={() => {
                              setActiveTool(tool.id);
                              if (tool.id !== 'select') setSelectedId(null);
                            }}
                            className={`flex h-11 flex-col items-center justify-center gap-0.5 rounded-xl px-1 transition-colors ${
                              isActive ? 'bg-rose-600 text-white' : 'bg-white/5 text-slate-300 hover:bg-white/10'
                            }`}
                          >
                            <Icon className="h-4 w-4" />
                            <span className="text-[9px] font-medium whitespace-nowrap">{tool.label}</span>
                          </button>
                        );
                      })}
                    </div>
                  </div>
                </div>
                </div>
                )}
              </div>
            </div>
          </div>

          <div className="mt-3 flex flex-wrap items-center justify-center gap-2 text-xs text-slate-500">
            <span>Scroll or pinch to zoom · Drag to pan in Move mode</span>
            <span aria-hidden="true">·</span>
            <button
              type="button"
              onClick={() => applyCanvasZoom(canvasZoom - 0.5)}
              className="rounded-md border border-slate-300 bg-white px-2 py-0.5 font-mono text-[11px] font-semibold text-slate-700 hover:bg-slate-50"
            >
              −
            </button>
            <span className="font-mono text-[11px] font-semibold text-slate-700">
              {canvasZoom.toFixed(1)}×
            </span>
            <button
              type="button"
              onClick={() => applyCanvasZoom(canvasZoom + 0.5)}
              className="rounded-md border border-slate-300 bg-white px-2 py-0.5 font-mono text-[11px] font-semibold text-slate-700 hover:bg-slate-50"
            >
              +
            </button>
          </div>
        </div>

        {/* Right Column: Controls, Pen/Ruler Quick Panel & Layer Inspector */}
        <div className="space-y-5 lg:col-span-5">
          <div>
            <div className="text-xs font-medium text-slate-500">
              <span>iOS 16.0+</span>
              <span aria-hidden="true" className="mx-2">·</span>
              <span>iPhone 11 Pro Max &amp; Newer</span>
              <span aria-hidden="true" className="mx-2">·</span>
              <span>Interactive Preview</span>
            </div>
            <h1 className="mt-2 text-3xl font-extrabold tracking-tight text-slate-900">
              Precision Markup, Ruler &amp; Calligraphic Nibs
            </h1>
            <p className="mt-2 text-sm leading-relaxed text-slate-600">
              Organized into 4 clean tool groups with an on-canvas straightedge ruler, 5 expressive pen nib styles, ink opacity control, and Pro Max thumb-zone ergonomics.
            </p>
          </div>

          {/* Pro Max Viewport Frame Selector */}
          <div className="rounded-xl border border-slate-200 bg-white p-4">
            <div className="mb-2.5 text-xs font-semibold text-slate-700">iPhone Pro Max Viewport</div>
            <div className="grid grid-cols-3 gap-1.5 rounded-lg bg-slate-100 p-1">
              <button
                type="button"
                onClick={() => setDeviceModel('iphone11promax')}
                className={`rounded-md px-2 py-2 text-[11px] font-semibold transition-colors whitespace-nowrap ${
                  deviceModel === 'iphone11promax'
                    ? 'bg-white text-slate-900 shadow-sm'
                    : 'text-slate-600 hover:text-slate-900'
                }`}
              >
                11 Pro Max (6.5&quot;)
              </button>
              <button
                type="button"
                onClick={() => setDeviceModel('iphone15promax')}
                className={`rounded-md px-2 py-2 text-[11px] font-semibold transition-colors whitespace-nowrap ${
                  deviceModel === 'iphone15promax'
                    ? 'bg-white text-slate-900 shadow-sm'
                    : 'text-slate-600 hover:text-slate-900'
                }`}
              >
                15 Pro Max (6.7&quot;)
              </button>
              <button
                type="button"
                onClick={() => setDeviceModel('iphone16promax')}
                className={`rounded-md px-2 py-2 text-[11px] font-semibold transition-colors whitespace-nowrap ${
                  deviceModel === 'iphone16promax'
                    ? 'bg-white text-slate-900 shadow-sm'
                    : 'text-slate-600 hover:text-slate-900'
                }`}
              >
                16 Pro Max (6.9&quot;)
              </button>
            </div>
          </div>

          {/* Quick Nib & Ruler Studio Controls */}
          <div className="rounded-xl border border-slate-200 bg-white p-4 space-y-3.5">
            <div className="flex items-center justify-between">
              <span className="text-xs font-semibold text-slate-700">Pen Nib, Thickness &amp; Ink Density</span>
              <button
                type="button"
                onClick={() => setRuler((prev) => ({ ...prev, visible: !prev.visible }))}
                className={`inline-flex items-center gap-1.5 rounded-lg px-2.5 py-1 text-xs font-semibold transition-colors ${
                  ruler.visible
                    ? 'bg-rose-600 text-white'
                    : 'border border-slate-200 bg-slate-50 text-slate-700 hover:bg-slate-100'
                }`}
              >
                <Ruler className="h-3.5 w-3.5" />
                <span>{ruler.visible ? 'Ruler Active' : 'Enable Ruler'}</span>
              </button>
            </div>

            <div className="grid grid-cols-5 gap-1.5">
              {PEN_NIB_STYLES.map((nib) => (
                <button
                  key={nib.id}
                  type="button"
                  onClick={() => {
                    setNibStyle(nib.id);
                    setActiveGroup('draw');
                    if (activeTool !== 'pen' && activeTool !== 'highlighter' && activeTool !== 'line') {
                      setActiveTool('pen');
                    }
                  }}
                  className={`rounded-lg border py-1.5 text-xs font-medium transition-colors ${
                    nibStyle === nib.id
                      ? 'border-rose-600 bg-rose-50 text-rose-700'
                      : 'border-slate-200 bg-slate-50 text-slate-700 hover:bg-slate-100'
                  }`}
                >
                  {nib.label}
                </button>
              ))}
            </div>

            <div className="grid grid-cols-2 gap-4">
              <div>
                <div className="mb-1 flex justify-between text-[11px] text-slate-600 tabular-nums">
                  <span>Size</span>
                  <span className="font-mono font-semibold">{strokeWidth} pt</span>
                </div>
                <input
                  type="range"
                  min={1.5}
                  max={18}
                  step={0.5}
                  value={strokeWidth}
                  onChange={(e) => setStrokeWidth(Number(e.target.value))}
                  className="w-full accent-rose-600"
                />
              </div>
              <div>
                <div className="mb-1 flex justify-between text-[11px] text-slate-600 tabular-nums">
                  <span>Ink Opacity</span>
                  <span className="font-mono font-semibold">{Math.round(strokeOpacity * 100)}%</span>
                </div>
                <input
                  type="range"
                  min={0.2}
                  max={1.0}
                  step={0.05}
                  value={strokeOpacity}
                  onChange={(e) => setStrokeOpacity(Number(e.target.value))}
                  className="w-full accent-rose-600"
                />
              </div>
            </div>
          </div>

          {/* Sample Canvas & Upload */}
          <div className="rounded-xl border border-slate-200 bg-white p-4">
            <div className="mb-2.5 flex items-center justify-between">
              <span className="text-xs font-semibold text-slate-700">Sample Canvas</span>
              <button
                type="button"
                onClick={() => fileInputRef.current?.click()}
                className="inline-flex items-center gap-1.5 text-xs font-semibold text-rose-600 hover:text-rose-700"
              >
                <Upload className="h-3.5 w-3.5" />
                <span>Upload Photo</span>
              </button>
              <input
                ref={fileInputRef}
                type="file"
                accept="image/*"
                onChange={handleUploadImage}
                className="hidden"
              />
            </div>

            <div className="grid grid-cols-3 gap-2">
              {SAMPLE_SCENES.map((scene) => {
                const active = !customImageUrl && activeSceneId === scene.id;
                return (
                  <button
                    key={scene.id}
                    type="button"
                    onClick={() => handleSelectScene(scene)}
                    className={`rounded-lg border px-2.5 py-2 text-xs font-medium transition-colors whitespace-nowrap truncate ${
                      active
                        ? 'border-rose-600 bg-rose-50 text-rose-700'
                        : 'border-slate-200 bg-slate-50 text-slate-700 hover:bg-slate-100'
                    }`}
                  >
                    {scene.label}
                  </button>
                );
              })}
            </div>
            {naturalDims && (
              <div className="mt-2.5 flex items-center justify-between text-[11px] text-slate-500 tabular-nums">
                <span>
                  Original: {naturalDims.width} × {naturalDims.height} px
                </span>
                <span>
                  {originalFileMeta ? `${Math.round(originalFileMeta.bytes / 1024)} KB · Lossless size match` : 'Full resolution preserved'}
                </span>
              </div>
            )}
          </div>

          {/* Ergonomic Precision Toggles */}
          <div className="rounded-xl border border-slate-200 bg-white p-4 space-y-2.5">
            <div className="text-xs font-semibold text-slate-700">Precision &amp; Privacy Controls</div>

            <div className="rounded-lg border border-slate-100 px-3 py-2">
              <label className="flex cursor-pointer items-center justify-between gap-3">
                <div className="flex items-center gap-2.5">
                  <Crosshair className="h-4 w-4 text-rose-600" />
                  <div>
                    <div className="text-xs font-semibold text-slate-900">Touch &amp; Drag Magnifying Loupe</div>
                    <div className="text-[11px] text-slate-500">Live zoomed reticle above finger while drawing or moving</div>
                  </div>
                </div>
                <input
                  type="checkbox"
                  checked={loupeEnabled}
                  onChange={(e) => setLoupeEnabled(e.target.checked)}
                  className="h-4 w-4 accent-rose-600"
                />
              </label>
              {loupeEnabled && (
                <div className="mt-2 flex items-center gap-1.5 pl-6">
                  <span className="text-[11px] text-slate-500">Zoom:</span>
                  {[2.0, 2.5, 3.0].map((z) => (
                    <button
                      key={z}
                      type="button"
                      onClick={() => setLoupeZoom(z)}
                      className={`rounded-md px-2 py-0.5 font-mono text-[11px] font-semibold transition-colors ${
                        loupeZoom === z
                          ? 'bg-rose-600 text-white'
                          : 'bg-slate-100 text-slate-700 hover:bg-slate-200'
                      }`}
                    >
                      {z.toFixed(1)}×
                    </button>
                  ))}
                </div>
              )}
            </div>

            <label className="flex cursor-pointer items-center justify-between gap-3 rounded-lg border border-slate-100 px-3 py-2 hover:bg-slate-50">
              <div className="flex items-center gap-2.5">
                <ScanEye className="h-4 w-4 text-rose-600" />
                <div>
                  <div className="text-xs font-semibold text-slate-900">Smart 45° / 90° Angle Snap</div>
                  <div className="text-[11px] text-slate-500">Auto-aligns arrows &amp; lines within ±6.5°</div>
                </div>
              </div>
              <input
                type="checkbox"
                checked={smartSnap}
                onChange={(e) => setSmartSnap(e.target.checked)}
                className="h-4 w-4 accent-rose-600"
              />
            </label>

            <div className="flex items-center gap-2 pt-1">
              <button
                type="button"
                onClick={() => setShowPrivacyModal(true)}
                className="flex flex-1 items-center justify-center gap-1.5 rounded-lg bg-slate-900 px-3 py-2 text-xs font-semibold text-white transition-colors hover:bg-slate-800 whitespace-nowrap"
              >
                <EyeOff className="h-3.5 w-3.5" />
                <span>Run Vision Privacy Scan</span>
              </button>
              <button
                type="button"
                onClick={() => {
                  pushUndo(annotations);
                  setAnnotations([]);
                  setSelectedId(null);
                  setNextStep(1);
                }}
                className="inline-flex items-center gap-1.5 rounded-lg border border-slate-200 bg-white px-3 py-2 text-xs font-semibold text-slate-700 transition-colors hover:bg-slate-50 whitespace-nowrap"
              >
                <RotateCcw className="h-3.5 w-3.5" />
                <span>Clear</span>
              </button>
            </div>
          </div>

          {/* Non-Destructive Layer Inspector */}
          <div className="rounded-xl border border-slate-200 bg-white p-4">
            <div className="mb-2 flex items-center justify-between">
              <span className="text-xs font-semibold text-slate-700">Non-Destructive Layers</span>
              <span className="font-mono text-xs text-slate-500 tabular-nums">{annotations.length} items</span>
            </div>
            {annotations.length === 0 ? (
              <div className="py-4 text-center text-xs text-slate-500">
                No annotations yet. Draw on the screen or enable the Ruler for straight lines.
              </div>
            ) : (
              <div className="max-h-36 divide-y divide-slate-100 overflow-y-auto">
                {annotations.map((ann, idx) => (
                  <div
                    key={ann.id}
                    className={`flex items-center justify-between py-2 text-xs ${
                      selectedId === ann.id ? 'font-semibold text-rose-600' : 'text-slate-700'
                    }`}
                  >
                    <button
                      type="button"
                      onClick={() => {
                        setActiveGroup('edit');
                        setActiveTool('select');
                        setSelectedId(ann.id);
                      }}
                      className="flex items-center gap-2 text-left"
                    >
                      <span
                        className="h-2.5 w-2.5 rounded-full border border-slate-300"
                        style={{ backgroundColor: ann.color, opacity: ann.opacity }}
                      />
                      <span className="capitalize">
                        {idx + 1}. {ann.tool === 'stepBadge' ? `Step #${ann.stepNumber}` : ann.tool}
                      </span>
                      {(ann.tool === 'pen' || ann.tool === 'highlighter' || ann.tool === 'line') && (
                        <span className="text-[11px] text-slate-400">
                          {ann.nibStyle} · {ann.strokeWidth}pt · {Math.round(ann.opacity * 100)}%
                        </span>
                      )}
                    </button>
                    <button
                      type="button"
                      onClick={() => {
                        pushUndo(annotations);
                        setAnnotations((prev) => prev.filter((item) => item.id !== ann.id));
                        if (selectedId === ann.id) setSelectedId(null);
                      }}
                      className="p-1 text-slate-400 hover:text-rose-600"
                      aria-label="Remove layer"
                    >
                      <Trash2 className="h-3.5 w-3.5" />
                    </button>
                  </div>
                ))}
              </div>
            )}
          </div>
        </div>
      </div>
    </section>
  );
}

// MARK: - Canvas Geometry, Ruler & Nib Drawing Helpers

function projectPointOntoRuler(
  pt: NormPoint,
  ruler: RulerConfig,
  fixedSide?: number
): { point: NormPoint; side: number } {
  const px = pt.x * CANVAS_W;
  const py = pt.y * CANVAS_H;
  const cx = ruler.center.x * CANVAS_W;
  const cy = ruler.center.y * CANVAS_H;

  const rad = (ruler.angleDeg * Math.PI) / 180;
  const ux = Math.cos(rad);
  const uy = Math.sin(rad);
  const nx = -uy;
  const ny = ux;

  const vx = px - cx;
  const vy = py - cy;
  const along = vx * ux + vy * uy;
  const perp = vx * nx + vy * ny;
  const side = fixedSide ?? (perp >= 0 ? 1 : -1);

  const outX = cx + along * ux + side * RULER_HALF_THICKNESS_PX * nx;
  const outY = cy + along * uy + side * RULER_HALF_THICKNESS_PX * ny;

  return {
    point: {
      x: Math.min(1, Math.max(0, outX / CANVAS_W)),
      y: Math.min(1, Math.max(0, outY / CANVAS_H)),
    },
    side,
  };
}

function drawFreehandNibStroke(
  ctx: CanvasRenderingContext2D,
  item: WebAnnotation,
  width: number,
  height: number,
  scaleFactor = 1
) {
  if (item.points.length < 2) return;
  const pts = item.points.map((p) => ({ x: p.x * width, y: p.y * height }));
  const alpha = item.tool === 'highlighter' ? Math.min(0.45, item.opacity * 0.45) : item.opacity;
  const baseWidth = (item.tool === 'highlighter' ? item.strokeWidth * 2.8 : item.strokeWidth) * scaleFactor;

  ctx.save();
  ctx.globalAlpha = alpha;
  ctx.strokeStyle = item.color;

  if (item.nibStyle === 'calligraphy') {
    ctx.lineCap = 'round';
    const nibAngle = Math.PI / 4.5;
    for (let i = 1; i < pts.length; i++) {
      const p0 = pts[i - 1];
      const p1 = pts[i];
      const segAngle = Math.atan2(p1.y - p0.y, p1.x - p0.x);
      const factor = 0.35 + 0.85 * Math.abs(Math.sin(segAngle - nibAngle));
      ctx.lineWidth = Math.max(1.5 * scaleFactor, baseWidth * factor);
      ctx.beginPath();
      ctx.moveTo(p0.x, p0.y);
      ctx.lineTo(p1.x, p1.y);
      ctx.stroke();
    }
    ctx.restore();
    return;
  }

  if (item.nibStyle === 'dashed') {
    ctx.setLineDash([baseWidth * 2.4, baseWidth * 1.7]);
  }

  ctx.lineWidth =
    item.nibStyle === 'fineliner'
      ? Math.max(1.5 * scaleFactor, baseWidth * 0.45)
      : item.nibStyle === 'chisel'
        ? baseWidth * 1.25
        : baseWidth;
  ctx.lineCap = item.nibStyle === 'chisel' ? 'square' : 'round';
  ctx.lineJoin = item.nibStyle === 'chisel' ? 'miter' : 'round';

  ctx.beginPath();
  ctx.moveTo(pts[0].x, pts[0].y);
  for (let i = 1; i < pts.length; i++) {
    ctx.lineTo(pts[i].x, pts[i].y);
  }
  ctx.stroke();
  ctx.restore();
}

function getNormRect(item: WebAnnotation) {
  if (item.tool === 'pen' || item.tool === 'highlighter') {
    if (item.points.length === 0) {
      return { x: item.start.x, y: item.start.y, w: 0.04, h: 0.04 };
    }
    let minX = item.points[0].x;
    let maxX = item.points[0].x;
    let minY = item.points[0].y;
    let maxY = item.points[0].y;
    for (const p of item.points) {
      minX = Math.min(minX, p.x);
      maxX = Math.max(maxX, p.x);
      minY = Math.min(minY, p.y);
      maxY = Math.max(maxY, p.y);
    }
    return { x: minX, y: minY, w: Math.max(0.02, maxX - minX), h: Math.max(0.02, maxY - minY) };
  }
  if (item.tool === 'stepBadge') {
    return { x: item.start.x - 0.045, y: item.start.y - 0.03, w: 0.09, h: 0.06 };
  }
  if (item.tool === 'text') {
    const w = Math.max(0.18, (item.text.length || 4) * 0.024);
    return { x: item.start.x - w * 0.5, y: item.start.y - 0.03, w, h: 0.06 };
  }
  if (item.tool === 'magnifier') {
    const r = Math.max(0.11, Math.hypot(item.end.x - item.start.x, item.end.y - item.start.y));
    return { x: item.start.x - r, y: item.start.y - r * 0.65, w: r * 2, h: r * 1.3 };
  }
  return {
    x: Math.min(item.start.x, item.end.x),
    y: Math.min(item.start.y, item.end.y),
    w: Math.max(0.02, Math.abs(item.end.x - item.start.x)),
    h: Math.max(0.02, Math.abs(item.end.y - item.start.y)),
  };
}

function hitTestAnnotation(item: WebAnnotation, pt: NormPoint): boolean {
  const r = getNormRect(item);
  const pad = 0.03;
  return (
    pt.x >= r.x - pad &&
    pt.x <= r.x + r.w + pad &&
    pt.y >= r.y - pad &&
    pt.y <= r.y + r.h + pad
  );
}

function snapNormPoint(start: NormPoint, end: NormPoint, aspect: number): NormPoint {
  const dx = (end.x - start.x) * aspect;
  const dy = end.y - start.y;
  const dist = Math.hypot(dx, dy);
  if (dist < 0.03) return end;
  const angle = Math.atan2(dy, dx);
  const step = Math.PI / 4;
  const nearest = Math.round(angle / step) * step;
  const diff = Math.abs(angle - nearest);
  if (diff <= (6.5 * Math.PI) / 180) {
    return {
      x: Math.min(1, Math.max(0, start.x + (Math.cos(nearest) * dist) / aspect)),
      y: Math.min(1, Math.max(0, start.y + Math.sin(nearest) * dist)),
    };
  }
  return end;
}

function drawTaperedArrow(
  ctx: CanvasRenderingContext2D,
  x1: number,
  y1: number,
  x2: number,
  y2: number,
  color: string,
  width: number,
  headScale = 1.0
) {
  const dx = x2 - x1;
  const dy = y2 - y1;
  const len = Math.hypot(dx, dy);
  if (len < 6) return;

  const angle = Math.atan2(dy, dx);
  const clampedHead = Math.max(0.5, Math.min(2.0, headScale));
  const headLen = Math.min(len * 0.48, Math.max(20, width * 4.4 * clampedHead));
  const headW = headLen * 0.88 * Math.max(0.75, Math.min(1.35, 0.7 + 0.3 * clampedHead));
  const tailW = Math.max(2.0, width * 0.55);
  const shaftEndW = width * 1.25;

  const ux = Math.cos(angle);
  const uy = Math.sin(angle);
  const px = -uy;
  const py = ux;

  const neckDist = len - headLen * 0.72;
  const nx = x1 + ux * neckDist;
  const ny = y1 + uy * neckDist;

  ctx.save();
  ctx.shadowColor = 'rgba(0,0,0,0.28)';
  ctx.shadowBlur = 5;
  ctx.shadowOffsetY = 2;
  ctx.fillStyle = color;
  ctx.beginPath();
  ctx.moveTo(x1 + px * tailW * 0.5, y1 + py * tailW * 0.5);
  ctx.lineTo(nx + px * shaftEndW * 0.5, ny + py * shaftEndW * 0.5);
  ctx.lineTo(nx + px * headW * 0.5, ny + py * headW * 0.5);
  ctx.lineTo(x2, y2);
  ctx.lineTo(nx - px * headW * 0.5, ny - py * headW * 0.5);
  ctx.lineTo(nx - px * shaftEndW * 0.5, ny - py * shaftEndW * 0.5);
  ctx.lineTo(x1 - px * tailW * 0.5, y1 - py * tailW * 0.5);
  ctx.closePath();
  ctx.fill();
  ctx.restore();
}

function renderSceneComposition(
  ctx: CanvasRenderingContext2D,
  width: number,
  height: number,
  bgImg: HTMLImageElement | null,
  items: WebAnnotation[],
  selectedId: string | null,
  isPreview: boolean
) {
  const scaleFactor = isPreview ? 1 : width / CANVAS_W;
  ctx.clearRect(0, 0, width, height);

  if (bgImg && bgImg.complete && bgImg.naturalWidth > 0) {
    if (isPreview) {
      const scale = Math.max(width / bgImg.naturalWidth, height / bgImg.naturalHeight);
      const dw = bgImg.naturalWidth * scale;
      const dh = bgImg.naturalHeight * scale;
      const dx = (width - dw) / 2;
      const dy = (height - dh) / 2;
      ctx.drawImage(bgImg, dx, dy, dw, dh);
    } else {
      ctx.drawImage(bgImg, 0, 0, width, height);
    }
  } else {
    ctx.fillStyle = '#0F172A';
    ctx.fillRect(0, 0, width, height);
    ctx.fillStyle = '#1E293B';
    const step = 24 * scaleFactor;
    const dotR = Math.max(1, 1.2 * scaleFactor);
    for (let x = step; x < width; x += step) {
      for (let y = step; y < height; y += step) {
        ctx.beginPath();
        ctx.arc(x, y, dotR, 0, Math.PI * 2);
        ctx.fill();
      }
    }
  }

  for (const item of items) {
    const x1 = item.start.x * width;
    const y1 = item.start.y * height;
    const x2 = item.end.x * width;
    const y2 = item.end.y * height;

    if (item.tool === 'blur' || item.tool === 'pixelate') {
      const rx = Math.min(x1, x2);
      const ry = Math.min(y1, y2);
      const rw = Math.max(12 * scaleFactor, Math.abs(x2 - x1));
      const rh = Math.max(12 * scaleFactor, Math.abs(y2 - y1));

      if (item.tool === 'pixelate') {
        const tileSize = Math.max(8, Math.round(11 * scaleFactor));
        ctx.save();
        ctx.beginPath();
        ctx.roundRect(rx, ry, rw, rh, 6 * scaleFactor);
        ctx.clip();
        for (let py = ry; py < ry + rh; py += tileSize) {
          for (let px = rx; px < rx + rw; px += tileSize) {
            const seed = Math.abs(Math.sin(px * 12.9898 + py * 78.233)) % 1;
            const shade = Math.floor(24 + seed * 68);
            ctx.fillStyle = `rgb(${shade}, ${shade + 8}, ${shade + 18})`;
            ctx.fillRect(px, py, tileSize, tileSize);
          }
        }
        ctx.restore();
      } else {
        ctx.save();
        ctx.beginPath();
        ctx.roundRect(rx, ry, rw, rh, 8 * scaleFactor);
        ctx.clip();
        const blurPx = Math.max(6, Math.round(9 * scaleFactor));
        ctx.filter = `blur(${blurPx}px)`;
        ctx.drawImage(ctx.canvas, 0, 0);
        ctx.filter = 'none';
        ctx.fillStyle = 'rgba(15, 23, 42, 0.28)';
        ctx.fillRect(rx, ry, rw, rh);
        ctx.restore();
      }
      ctx.strokeStyle = 'rgba(255,255,255,0.45)';
      ctx.lineWidth = 1.2 * scaleFactor;
      ctx.strokeRect(rx, ry, rw, rh);
    } else if (item.tool === 'spotlight') {
      const rx = Math.min(x1, x2);
      const ry = Math.min(y1, y2);
      const rw = Math.max(18 * scaleFactor, Math.abs(x2 - x1));
      const rh = Math.max(18 * scaleFactor, Math.abs(y2 - y1));

      ctx.save();
      ctx.fillStyle = 'rgba(2, 6, 23, 0.62)';
      ctx.beginPath();
      ctx.rect(0, 0, width, height);
      ctx.roundRect(rx, ry, rw, rh, 10 * scaleFactor);
      ctx.fill('evenodd');
      ctx.strokeStyle = item.color;
      ctx.lineWidth = 2.4 * scaleFactor;
      ctx.strokeRect(rx, ry, rw, rh);
      ctx.restore();
    } else if (item.tool === 'arrow') {
      ctx.save();
      ctx.globalAlpha = item.opacity;
      drawTaperedArrow(
        ctx,
        x1,
        y1,
        x2,
        y2,
        item.color,
        item.strokeWidth * scaleFactor,
        item.arrowHeadScale ?? 1.0
      );
      ctx.restore();
    } else if (item.tool === 'line') {
      ctx.save();
      ctx.globalAlpha = item.opacity;
      ctx.strokeStyle = item.color;
      ctx.lineWidth = item.strokeWidth * scaleFactor;
      ctx.lineCap = item.nibStyle === 'chisel' ? 'square' : 'round';
      if (item.nibStyle === 'dashed') {
        ctx.setLineDash([item.strokeWidth * 2.4 * scaleFactor, item.strokeWidth * 1.7 * scaleFactor]);
      }
      ctx.beginPath();
      ctx.moveTo(x1, y1);
      ctx.lineTo(x2, y2);
      ctx.stroke();
      ctx.restore();
    } else if (item.tool === 'rectangle' || item.tool === 'roundedRect') {
      const rx = Math.min(x1, x2);
      const ry = Math.min(y1, y2);
      const rw = Math.abs(x2 - x1);
      const rh = Math.abs(y2 - y1);
      ctx.save();
      ctx.globalAlpha = item.opacity;
      ctx.strokeStyle = item.color;
      ctx.lineWidth = item.strokeWidth * scaleFactor;
      ctx.beginPath();
      if (item.tool === 'roundedRect') {
        ctx.roundRect(rx, ry, rw, rh, 12 * scaleFactor);
      } else {
        ctx.rect(rx, ry, rw, rh);
      }
      ctx.stroke();
      ctx.restore();
    } else if (item.tool === 'circle') {
      const rx = Math.min(x1, x2);
      const ry = Math.min(y1, y2);
      const rw = Math.abs(x2 - x1);
      const rh = Math.abs(y2 - y1);
      ctx.save();
      ctx.globalAlpha = item.opacity;
      ctx.strokeStyle = item.color;
      ctx.lineWidth = item.strokeWidth * scaleFactor;
      ctx.beginPath();
      ctx.ellipse(rx + rw / 2, ry + rh / 2, rw / 2, rh / 2, 0, 0, Math.PI * 2);
      ctx.stroke();
      ctx.restore();
    } else if (item.tool === 'pen' || item.tool === 'highlighter') {
      drawFreehandNibStroke(ctx, item, width, height, scaleFactor);
    } else if (item.tool === 'stepBadge') {
      const r = 15 * scaleFactor;
      ctx.save();
      ctx.shadowColor = 'rgba(0,0,0,0.35)';
      ctx.shadowBlur = 8 * scaleFactor;
      ctx.shadowOffsetY = 2 * scaleFactor;
      ctx.fillStyle = item.color;
      ctx.beginPath();
      ctx.arc(x1, y1, r, 0, Math.PI * 2);
      ctx.fill();
      ctx.strokeStyle = '#FFFFFF';
      ctx.lineWidth = 2.4 * scaleFactor;
      ctx.stroke();
      ctx.shadowBlur = 0;
      ctx.fillStyle = '#FFFFFF';
      ctx.font = `700 ${Math.round(14 * scaleFactor)}px -apple-system, BlinkMacSystemFont, sans-serif`;
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(String(item.stepNumber), x1, y1 + 0.5 * scaleFactor);
      ctx.restore();
    } else if (item.tool === 'text') {
      const label = item.text || 'Label';
      ctx.save();
      ctx.globalAlpha = item.opacity;
      ctx.font = `700 ${Math.round(15 * scaleFactor)}px -apple-system, BlinkMacSystemFont, sans-serif`;
      const metrics = ctx.measureText(label);
      const padX = 10 * scaleFactor;
      const boxW = metrics.width + padX * 2;
      const boxH = 28 * scaleFactor;
      ctx.fillStyle = 'rgba(15, 23, 42, 0.86)';
      ctx.beginPath();
      ctx.roundRect(x1 - boxW / 2, y1 - boxH / 2, boxW, boxH, 7 * scaleFactor);
      ctx.fill();
      ctx.strokeStyle = item.color;
      ctx.lineWidth = 2 * scaleFactor;
      ctx.stroke();
      ctx.fillStyle = '#FFFFFF';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(label, x1, y1 + 0.5 * scaleFactor);
      ctx.restore();
    } else if (item.tool === 'magnifier') {
      const radius = Math.max(36 * scaleFactor, Math.hypot(x2 - x1, y2 - y1));
      ctx.save();
      ctx.shadowColor = 'rgba(0,0,0,0.45)';
      ctx.shadowBlur = 12 * scaleFactor;
      ctx.beginPath();
      ctx.arc(x1, y1, radius, 0, Math.PI * 2);
      ctx.clip();
      const mag = item.magnification || 2.2;
      ctx.drawImage(
        ctx.canvas,
        x1 - radius / mag,
        y1 - radius / mag,
        (radius * 2) / mag,
        (radius * 2) / mag,
        x1 - radius,
        y1 - radius,
        radius * 2,
        radius * 2
      );
      ctx.restore();
      ctx.save();
      ctx.strokeStyle = item.color;
      ctx.lineWidth = 3.2 * scaleFactor;
      ctx.beginPath();
      ctx.arc(x1, y1, radius, 0, Math.PI * 2);
      ctx.stroke();
      ctx.strokeStyle = 'rgba(255,255,255,0.85)';
      ctx.lineWidth = 1.4 * scaleFactor;
      ctx.stroke();
      ctx.restore();
    }

    if (isPreview && item.id === selectedId) {
      const b = getNormRect(item);
      const bx = b.x * width - 7;
      const by = b.y * height - 7;
      const bw = b.w * width + 14;
      const bh = b.h * height + 14;

      ctx.save();
      ctx.strokeStyle = 'rgba(255,255,255,0.95)';
      ctx.lineWidth = 1.6;
      ctx.setLineDash([6, 4]);
      ctx.strokeRect(bx, by, bw, bh);
      ctx.setLineDash([]);

      // 4 Corner scale handles
      const corners = [
        [bx, by],
        [bx + bw, by],
        [bx, by + bh],
        [bx + bw, by + bh],
      ];
      for (const [cx, cy] of corners) {
        ctx.fillStyle = '#FFFFFF';
        ctx.strokeStyle = '#FF2D55';
        ctx.lineWidth = 1.8;
        ctx.beginPath();
        ctx.roundRect(cx - 5, cy - 5, 10, 10, 3);
        ctx.fill();
        ctx.stroke();
      }

      // Endpoint handles for arrow & line direction control
      if (item.tool === 'arrow' || item.tool === 'line') {
        const endpoints: Array<[number, number, boolean]> = [
          [item.start.x * width, item.start.y * height, false],
          [item.end.x * width, item.end.y * height, item.tool === 'arrow'],
        ];
        for (const [ex, ey, isHead] of endpoints) {
          ctx.fillStyle = '#FFFFFF';
          ctx.strokeStyle = item.color;
          ctx.lineWidth = 2.6;
          ctx.beginPath();
          ctx.arc(ex, ey, isHead ? 7.5 : 6, 0, Math.PI * 2);
          ctx.fill();
          ctx.stroke();
          if (isHead) {
            ctx.fillStyle = item.color;
            ctx.beginPath();
            ctx.arc(ex, ey, 2.4, 0, Math.PI * 2);
            ctx.fill();
          }
        }
      }
      ctx.restore();
    }
  }
}

function hitTestSelectionHandle(
  item: WebAnnotation,
  pt: NormPoint,
  width: number,
  height: number
): 'move' | 'startPoint' | 'endPoint' | 'topLeft' | 'topRight' | 'bottomLeft' | 'bottomRight' | null {
  const px = pt.x * width;
  const py = pt.y * height;

  if (item.tool === 'arrow' || item.tool === 'line') {
    const sx = item.start.x * width;
    const sy = item.start.y * height;
    const ex = item.end.x * width;
    const ey = item.end.y * height;
    if (Math.hypot(px - ex, py - ey) <= 18) return 'endPoint';
    if (Math.hypot(px - sx, py - sy) <= 18) return 'startPoint';
  }

  const b = getNormRect(item);
  const bx = b.x * width - 7;
  const by = b.y * height - 7;
  const bw = b.w * width + 14;
  const bh = b.h * height + 14;

  const corners: Array<['topLeft' | 'topRight' | 'bottomLeft' | 'bottomRight', number, number]> = [
    ['topLeft', bx, by],
    ['topRight', bx + bw, by],
    ['bottomLeft', bx, by + bh],
    ['bottomRight', bx + bw, by + bh],
  ];
  for (const [name, cx, cy] of corners) {
    if (Math.hypot(px - cx, py - cy) <= 14) return name;
  }

  if (px >= bx - 6 && px <= bx + bw + 6 && py >= by - 6 && py <= by + bh + 6) {
    return 'move';
  }
  return null;
}

function rotateWebAnnotation(item: WebAnnotation, degrees: number, width: number, height: number): WebAnnotation {
  const cx = ((item.start.x + item.end.x) * 0.5) * width;
  const cy = ((item.start.y + item.end.y) * 0.5) * height;
  const rad = (degrees * Math.PI) / 180;
  const cos = Math.cos(rad);
  const sin = Math.sin(rad);
  const rot = (p: NormPoint): NormPoint => {
    const dx = p.x * width - cx;
    const dy = p.y * height - cy;
    return {
      x: Math.min(1, Math.max(0, (cx + dx * cos - dy * sin) / width)),
      y: Math.min(1, Math.max(0, (cy + dx * sin + dy * cos) / height)),
    };
  };
  return {
    ...item,
    start: rot(item.start),
    end: rot(item.end),
    points: item.points.map(rot),
  };
}

function scaleWebAnnotation(item: WebAnnotation, factor: number): WebAnnotation {
  const b = getNormRect(item);
  const cx = item.tool === 'arrow' || item.tool === 'line' ? (item.start.x + item.end.x) * 0.5 : b.x + b.w * 0.5;
  const cy = item.tool === 'arrow' || item.tool === 'line' ? (item.start.y + item.end.y) * 0.5 : b.y + b.h * 0.5;
  const scalePt = (p: NormPoint): NormPoint => ({
    x: Math.min(1, Math.max(0, cx + (p.x - cx) * factor)),
    y: Math.min(1, Math.max(0, cy + (p.y - cy) * factor)),
  });
  return {
    ...item,
    start: scalePt(item.start),
    end: scalePt(item.end),
    points: item.points.map(scalePt),
    strokeWidth: Math.max(2, Math.min(28, item.strokeWidth * factor)),
  };
}

function canvasToBlob(
  canvas: HTMLCanvasElement,
  mimeType: string,
  quality?: number
): Promise<Blob | null> {
  return new Promise((resolve) => {
    canvas.toBlob((blob) => resolve(blob), mimeType, quality);
  });
}

async function encodeCanvasMatchingSize(
  canvas: HTMLCanvasElement,
  mimeType: string,
  targetBytes: number | null
): Promise<Blob | null> {
  if (mimeType === 'image/png' || !targetBytes) {
    return canvasToBlob(canvas, mimeType, 0.92);
  }

  let low = 0.25;
  let high = 0.99;
  let bestBlob: Blob | null = null;
  let bestDiff = Number.POSITIVE_INFINITY;

  for (let i = 0; i < 6; i++) {
    const mid = (low + high) / 2;
    const candidate = await canvasToBlob(canvas, mimeType, mid);
    if (!candidate) break;

    const diff = Math.abs(candidate.size - targetBytes);
    if (diff < bestDiff) {
      bestDiff = diff;
      bestBlob = candidate;
    }

    if (candidate.size > targetBytes) {
      high = mid;
    } else {
      low = mid;
    }
  }

  return bestBlob ?? canvasToBlob(canvas, mimeType, 0.9);
}

