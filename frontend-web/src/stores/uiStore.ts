import { create } from 'zustand';

interface UIState {
  /** Свёрнутость постоянного меню на десктопе (false — полное, true — только иконки). */
  sidebarCollapsed: boolean;
  /** Открытость выдвижного меню на мобильных (temporary Drawer). */
  mobileNavOpen: boolean;
  toggleSidebar: () => void;
  setSidebarCollapsed: (collapsed: boolean) => void;
  setMobileNavOpen: (open: boolean) => void;
}

export const uiStore = create<UIState>()((set) => ({
  sidebarCollapsed: false,
  mobileNavOpen: false,
  toggleSidebar: () => set((state) => ({ sidebarCollapsed: !state.sidebarCollapsed })),
  setSidebarCollapsed: (collapsed: boolean) => set({ sidebarCollapsed: collapsed }),
  setMobileNavOpen: (open: boolean) => set({ mobileNavOpen: open }),
}));
