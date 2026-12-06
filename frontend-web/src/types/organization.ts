import { BaseEntity } from './common';

export interface Organization extends BaseEntity {
  name: string;
  address: string | null;
  is_active: boolean;
}

export interface OrganizationCreate {
  name: string;
  address?: string | null;
}

export interface OrganizationUpdate {
  name?: string | null;
  address?: string | null;
  is_active?: boolean | null;
}

export interface EnterpriseTreeItem {
  id: string;
  name: string;
  address: string | null;
  is_active: boolean;
  departments: DepartmentTreeItem[];
}

export interface DepartmentTreeItem {
  id: string;
  name: string;
  parent_id: string | null;
  is_active: boolean;
  children: DepartmentTreeItem[];
}

export interface OrganizationTreeItem {
  id: string;
  name: string;
  address: string | null;
  is_active: boolean;
  enterprises: EnterpriseTreeItem[];
}
