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
