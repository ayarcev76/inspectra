export type UserRole = 'admin' | 'inspector' | 'manager' | 'contractor';

export type UserScopeLevel = 'admin' | 'organization' | 'enterprise' | 'department';

export interface UserRoleEntry {
  id: string;
  user_id: string;
  enterprise_id: string | null;
  organization_id: string | null;
  department_id: string | null;
  contractor_organization_id: string | null;
  scope_level: UserScopeLevel;
  role: UserRole;
  created_at: string;
}

export type Status = 'active' | 'inactive' | 'pending' | 'completed' | 'archived';

export interface BaseEntity {
  id: string;
  created_at: string;
  updated_at: string;
}
