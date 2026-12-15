import { beforeEach, describe, expect, it, vi } from 'vitest';

const getMock = vi.fn();
const putMock = vi.fn();
const postMock = vi.fn();

vi.mock('@/api/client', () => ({
  default: {
    get: (...args: unknown[]) => getMock(...args),
    put: (...args: unknown[]) => putMock(...args),
    post: (...args: unknown[]) => postMock(...args),
  },
}));

import { getMyProfile, updateMyProfile } from '@/api/users';

describe('/users/me в API-клиенте', () => {
  beforeEach(() => {
    getMock.mockReset();
    putMock.mockReset();
  });

  it('getMyProfile запрашивает /users/me', async () => {
    getMock.mockResolvedValue({ data: { id: 'u-1', email: 'a@b.c', full_name: 'Тест' } });
    const result = await getMyProfile();
    expect(getMock).toHaveBeenCalledWith('/users/me');
    expect(result.email).toBe('a@b.c');
  });

  it('updateMyProfile отправляет только поля профиля backend', async () => {
    putMock.mockResolvedValue({ data: { id: 'u-1' } });
    await updateMyProfile({
      full_name: 'Иван Иванов',
      email: 'ivan@test.com',
      manager_email: 'boss@test.com',
    });
    expect(putMock).toHaveBeenCalledWith('/users/me', {
      full_name: 'Иван Иванов',
      email: 'ivan@test.com',
      manager_email: 'boss@test.com',
    });
  });
});
