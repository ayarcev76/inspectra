import { BaseEntity } from './common';
import { ChecklistDependency, ItemFlags, NormativeRef, TimeEstimate } from './checklist';

// Inspection types match backend Inspection model
export type InspectionStatus = 'draft' | 'in_progress' | 'completed' | 'archived';
export type ChecklistType = 'repair' | 'hot_work' | 'work_at_height' | 'gas_dangerous' | 'earth_work' | 'lifting' | 'electrical' | 'workspace';
export type AnswerStatus = 'pass' | 'fail' | 'na';

export interface InspectionChecklist extends BaseEntity {
  inspection_id: string;
  checklist_id: string;
  checklist_type: ChecklistType;
  /** Код типа чек-листа, как его отдаёт API. */
  checklist_type_code?: string;
  status: InspectionStatus;
  started_at: string | null;
  completed_at: string | null;
  // Derived fields from API response
  checklist_name?: string;
  answers?: InspectionItemAnswer[];
  /** Общее число пунктов шаблона (для подсчёта неотвеченных). */
  total_items?: number | null;
  /** Сколько пунктов уже имеют ответ. */
  answered_count?: number;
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
  is_auto?: boolean;
  photos?: InspectionPhoto[];
  // Обогащённые поля из API (getInspectionById)
  question?: string;
  item_number?: string | null;
  normative_refs?: NormativeRef[];
  flags?: ItemFlags | null;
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
  enterprise_name?: string | null;
  department_id: string | null;
  department_name?: string | null;
  department_path?: string[];
  primary_inspector_id: string;
  primary_inspector_name?: string | null;
  secondary_inspector_id?: string | null;
  work_order_no?: string | null;
  inspection_no: string;
  checklist_types: string[];
  status: InspectionStatus;
  started_at: string | null;
  completed_at: string | null;
  submitted_at: string | null;
  created_at: string;
  score?: number;
  violations_count?: number;
  source?: string;
  workplace?: string | null;
  contractor_organization_id?: string | null;
  contractor_organization_name?: string | null;
  work_permits?: InspectionWorkPermit[];
  title?: string;
  description?: string;
  checklists?: InspectionChecklist[];
}

export interface InspectionWorkPermit {
  id?: string;
  checklist_type_code: string;
  permit_number?: string | null;
  permit_issued_at?: string | null;
  is_absent: boolean;
}

export interface InspectionCreate {
  enterprise_id: string;
  department_id?: string;
  checklist_types: string[];
  workplace?: string | null;
  contractor_organization_id?: string | null;
  work_permits?: InspectionWorkPermit[];
}

// === Checklist Filler Types ===

export interface ChecklistQuestion {
  item_id: string;
  section_name: string;
  section_order: number;
  question: string;
  order_index: number;
  item_number?: string | null;
  category: string | null;
  flags: ItemFlags | null;
  normative_refs?: NormativeRef[] | null;
  time_estimate: TimeEstimate | null;
  answer: InspectionItemAnswer | null;
}

export interface SectionGroup {
  section_id: string;
  section_name: string;
  order_index: number;
  description: string | null;
  questions: ChecklistQuestion[];
}

export interface ChecklistQuestions {
  checklist_id: string;
  checklist_type_code: string;
  checklist_name: string;
  sections: SectionGroup[];
  dependencies?: ChecklistDependency[];
}

export interface AnswerSaveResponse {
  score: number;
  violations_count: number;
  answered_count: number;
  total_count: number;
  warnings: string[];
  /** Соответствие checklist_item_id -> answer_id (для прикрепления фото) */
  answer_ids?: Record<string, string>;
}

export interface AnswerSaveRequest {
  inspection_checklist_id: string;
  answers: Array<{
    checklist_item_id: string;
    status: AnswerStatus;
    na_subtype?: string | null;
    comment?: string | null;
    is_auto?: boolean;
  }>;
}
