import { BaseEntity, UserRole, Status } from './common';

export interface User extends BaseEntity {
  email: string;
  full_name: string;
  role: UserRole;
  status: Status;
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
  user: User;
}
