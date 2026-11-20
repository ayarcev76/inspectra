export type UserRole = 'admin' | 'manager' | 'inspector' | 'viewer';
export type Status = 'active' | 'inactive' | 'pending' | 'completed' | 'archived';

export interface BaseEntity {
  id: string;
  created_at: string;
  updated_at: string;
}
