export interface ContractorOrganization {
  id: string;
  name: string;
  address?: string | null;
  inn?: string | null;
  responsible_person?: string | null;
  phone?: string | null;
  email?: string | null;
  is_active: boolean;
  created_at?: string | null;
  updated_at?: string | null;
}

export interface ContractorOrganizationCreate {
  name: string;
  address?: string | null;
  inn?: string | null;
  responsible_person?: string | null;
  phone?: string | null;
  email?: string | null;
}

export interface ContractorOrganizationUpdate {
  name?: string;
  address?: string | null;
  inn?: string | null;
  responsible_person?: string | null;
  phone?: string | null;
  email?: string | null;
  is_active?: boolean;
}
