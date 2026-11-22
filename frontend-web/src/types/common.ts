export type UserRole = 'admin' | 'inspector' | 'coordinator' | 'scheduler';

export interface UserRoleEntry {
  id: string;
  user_id: string;
  enterprise_id: string | null;
  role: UserRole;
  created_at: string;
}

export type Status = 'active' | 'inactive' | 'pending' | 'completed' | 'archived';

export interface BaseEntity {
  id: string;
  created_at: string;
  updated_at: string;
}
