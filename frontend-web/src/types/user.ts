import { BaseEntity, UserRole, Status, UserRoleEntry } from './common';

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
    roles: UserRole[];
  };
}
