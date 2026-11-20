import { BaseEntity, Status } from './common';

export type InspectionStatus = 'scheduled' | 'in_progress' | 'completed' | 'cancelled' | 'overdue';
export type InspectionType = 'planned' | 'unplanned' | 'recurring' | 'targeted';

export interface ChecklistItem {
  id: string;
  question: string;
  category: string;
  weight: number;
  required: boolean;
}

export interface Answer {
  id: string;
  question_id: string;
  answer: string;
  comment?: string;
  file_urls?: string[];
}

export interface Inspection extends BaseEntity {
  title: string;
  description: string;
  type: InspectionType;
  status: InspectionStatus;
  checklist_id: string;
  platform_id: string;
  inspector_id: string;
  scheduled_date: string;
  completed_date?: string;
  score?: number;
  violations_count: number;
  answers: Answer[];
}

export interface InspectionCreate {
  title: string;
  description: string;
  type: InspectionType;
  checklist_id: string;
  platform_id: string;
  inspector_id: string;
  scheduled_date: string;
}

export interface Violation extends BaseEntity {
  inspection_id: string;
  description: string;
  severity: 'low' | 'medium' | 'high' | 'critical';
  status: 'open' | 'in_progress' | 'resolved' | 'closed';
  responsible_person?: string;
  resolved_date?: string;
}
