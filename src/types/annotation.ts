export type ToolGroup = 'draw' | 'shapes' | 'focus' | 'edit';

export type PenNibStyle = 'round' | 'calligraphy' | 'chisel' | 'dashed' | 'fineliner';

export type AnnotationTool =
  | 'select'
  | 'arrow'
  | 'rectangle'
  | 'roundedRect'
  | 'circle'
  | 'line'
  | 'pen'
  | 'highlighter'
  | 'text'
  | 'stepBadge'
  | 'spotlight'
  | 'magnifier'
  | 'pixelate'
  | 'blur';

export interface NormPoint {
  x: number;
  y: number;
}

export interface WebAnnotation {
  id: string;
  tool: AnnotationTool;
  start: NormPoint;
  end: NormPoint;
  points: NormPoint[];
  color: string;
  strokeWidth: number;
  nibStyle: PenNibStyle;
  opacity: number;
  text: string;
  stepNumber: number;
  magnification: number;
  arrowHeadScale?: number;
}

export interface RulerConfig {
  visible: boolean;
  center: NormPoint;
  angleDeg: number;
}

export interface PrivacyCandidate {
  id: string;
  category: 'Face' | 'Amount' | 'Location' | 'Signage';
  label: string;
  rect: { x: number; y: number; width: number; height: number };
  selected: boolean;
}

export type DeviceFrameModel = 'iphone11promax' | 'iphone15promax' | 'iphone16promax';

export interface SampleScene {
  id: string;
  label: string;
  imageUrl: string | null;
  defaultAnnotations: WebAnnotation[];
  privacyCandidates: PrivacyCandidate[];
}

export const COLOR_PRESETS = [
  { id: 'crimson', name: 'Crimson', hex: '#FF2D55' },
  { id: 'amber', name: 'Amber', hex: '#FF9F0A' },
  { id: 'azure', name: 'Azure', hex: '#0A84FF' },
  { id: 'emerald', name: 'Emerald', hex: '#30D158' },
  { id: 'violet', name: 'Violet', hex: '#BF5AF2' },
  { id: 'white', name: 'White', hex: '#FFFFFF' },
  { id: 'carbon', name: 'Carbon', hex: '#1C1C1E' },
] as const;

export const PEN_NIB_STYLES: { id: PenNibStyle; label: string }[] = [
  { id: 'round', label: 'Round' },
  { id: 'calligraphy', label: 'Fountain' },
  { id: 'chisel', label: 'Chisel' },
  { id: 'dashed', label: 'Dashed' },
  { id: 'fineliner', label: 'Fine' },
];

export const STROKE_SIZE_PRESETS = [
  { id: 'xs', label: 'XS', width: 2 },
  { id: 's', label: 'S', width: 4 },
  { id: 'm', label: 'M', width: 6.5 },
  { id: 'l', label: 'L', width: 10.5 },
  { id: 'xl', label: 'XL', width: 16 },
] as const;
