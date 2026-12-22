import { BaseEntity } from './common';

export type ChecklistType = 'repair' | 'hot_work' | 'work_at_height' | 'gas_dangerous' | 'earth_work' | 'lifting' | 'electrical' | 'workspace';

/** Сущность типа чек-листа из БД (редактируемый через UI) */
export interface ChecklistTypeEntity extends BaseEntity {
  code: string;
  name: string;
  description: string | null;
  is_active: boolean;
  order_index: number;
}

export interface ChecklistSection extends BaseEntity {
  checklist_id: string;
  name: string;
  order_index: number;
  description: string | null;
  items?: ChecklistItem[];
}

export interface ChecklistItem extends BaseEntity {
  section_id: string;
  question: string;
  order_index: number;
  category: string | null;
  normative_refs?: NormativeRef[];
  flags?: ItemFlags;
  time_estimate?: TimeEstimate;
}

export interface NormativeRef extends BaseEntity {
  item_id: string;
  normative_doc: string;
  normative_clause: string;
  normative_text: string | null;
}

export interface ItemFlags extends BaseEntity {
  item_id: string;
  stop_work: boolean;
  gross_violation: boolean;
  safety_rule_id: string | null;
  photo_required_yes: boolean;
  photo_required_no: boolean;
  allow_na: boolean;
}

export interface TimeEstimate extends BaseEntity {
  item_id: string;
  estimated_seconds: number;
  weight: number;
}

export interface ChecklistDependency {
  id?: string;
  checklist_id?: string;
  trigger_item_id: string;
  dependent_item_id: string;
  trigger_status: 'pass' | 'fail' | 'na' | string;
  auto_status: 'pass' | 'fail' | 'na';
  auto_na_subtype: 'not_required' | 'no_data' | 'cannot_check' | null;
}

export interface ChecklistDependencyCreate {
  trigger_client_item_id: string;
  dependent_client_item_id: string;
  trigger_status?: 'pass' | 'fail' | 'na';
  auto_status: 'pass' | 'fail' | 'na';
  auto_na_subtype?: 'not_required' | 'no_data' | 'cannot_check' | null;
}

export interface Checklist extends BaseEntity {
  name: string;
  type: ChecklistType;
  version: number;
  is_active: boolean;
  enterprise_id: string | null;
  description?: string;
  sections?: ChecklistSection[];
  dependencies?: ChecklistDependency[];
}

export interface ChecklistCreate {
  name: string;
  type: ChecklistType;
  version?: number;
  enterprise_id?: string;
}

export interface ChecklistUpdate {
  name?: string;
  type?: ChecklistType;
  version?: number;
  is_active?: boolean;
  enterprise_id?: string;
}
