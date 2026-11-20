import { BaseEntity } from './common';

// Inspection types match backend Inspection model
export type InspectionStatus = 'draft' | 'in_progress' | 'completed' | 'submitted' | 'archived';
export type ChecklistType = 'repair' | 'hot_work' | 'work_at_height' | 'gas_dangerous' | 'earth_work' | 'lifting' | 'electrical' | 'workspace';
export type AnswerStatus = 'pass' | 'fail' | 'na';

export interface InspectionChecklist extends BaseEntity {
  inspection_id: string;
  checklist_id: string;
  checklist_type: ChecklistType;
  status: InspectionStatus;
  started_at: string | null;
  completed_at: string | null;
  // Derived fields from API response
  checklist_name?: string;
  answers?: InspectionItemAnswer[];
}

export interface InspectionItemAnswer extends BaseEntity {
  inspection_checklist_id: string;
  checklist_item_id: string;
  status: AnswerStatus;
  na_subtype: string | null;
  comment: string | null;
  answered_at: string | null;
  is_offline: boolean;
  synced_at: string | null;
  photos?: InspectionPhoto[];
}

export interface InspectionPhoto extends BaseEntity {
  answer_id: string;
  file_url: string;
  file_size: number | null;
  mime_type: string | null;
  latitude: number | null;
  longitude: number | null;
}

export interface Inspection extends BaseEntity {
  enterprise_id: string;
  department_id: string | null;
  primary_inspector_id: string;
  secondary_inspector_id: string | null;
  work_order_no: string | null;
  checklist_types: string[];
  status: InspectionStatus;
  started_at: string | null;
  completed_at: string | null;
  submitted_at: string | null;
  // Derived fields from API response
  title?: string;
  description?: string;
  score?: number;
  violations_count?: number;
  checklists?: InspectionChecklist[];
}

export interface InspectionCreate {
  enterprise_id: string;
  department_id?: string;
  primary_inspector_id: string;
  secondary_inspector_id?: string;
  work_order_no?: string;
  checklist_types: string[];
}
