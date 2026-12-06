import { BaseEntity, UserRole, Status, UserRoleEntry, UserScopeLevel } from './common';

export interface User extends BaseEntity {
  email: string;
  full_name: string;
  manager_email?: string;
  is_active: boolean;
  roles: UserRole[];
  user_roles: UserRoleEntry[];
  phone?: string;
  department?: string;
  last_login?: string;
  scope_level?: UserScopeLevel;
  organization_id?: string | null;
  enterprise_id?: string | null;
}

export interface LoginCredentials {
  email: string;
  password: string;
}

export interface AuthTokens {
  access_token: string;
  refresh_token: string;
  expires_in: number;
}

export interface LoginResponse {
  access_token: string;
  refresh_token: string;
  user: {
    id: string;
    email: string;
    full_name: string;
    is_active: boolean;
    created_at: string;
    updated_at: string;
    roles: UserRole[];
    user_roles?: UserRoleEntry[];
    scope_level?: UserScopeLevel;
    organization_id?: string | null;
    enterprise_id?: string | null;
  };
}
