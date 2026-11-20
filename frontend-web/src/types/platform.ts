import { BaseEntity, Status } from './common';

export interface Platform extends BaseEntity {
  name: string;
  code: string;
  description: string;
  parent_id: string | null;
  address: string;
  status: Status;
  contact_person?: string;
  contact_phone?: string;
  children?: Platform[];
}

export interface PlatformCreate {
  name: string;
  code: string;
  description: string;
  parent_id?: string | null;
  address: string;
  contact_person?: string;
  contact_phone?: string;
}

// Enterprise types (бэкенд модель)
export interface Enterprise extends BaseEntity {
  name: string;
  address: string | null;
  is_active: boolean;
  coordinator_id: string | null;
}

// SubDepartment types (бэкенд модель)
export interface SubDepartment extends BaseEntity {
  enterprise_id: string;
  parent_id: string | null;
  name: string;
  order_index: number;
  is_active: boolean;
}
