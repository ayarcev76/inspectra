import { ReactNode } from 'react';
import {
  Box,
  Drawer,
  AppBar as MuiAppBar,
  Toolbar,
  Typography,
  IconButton,
  List,
  ListItem,
  ListItemButton,
  ListItemIcon,
  ListItemText,
  Divider,
  ListItemButtonProps,
  useMediaQuery,
  useTheme,
} from '@mui/material';
import {
  Menu as MenuIcon,
  Dashboard as DashboardIcon,
  Assessment as AssessmentIcon,
  Checklist as ChecklistIcon,
  Business as BusinessIcon,
  People as PeopleIcon,
  ExitToApp as LogoutIcon,
  ChevronLeft as ChevronLeftIcon,
  ChevronRight as ChevronRightIcon,
  Assignment as AssignmentIcon,
} from '@mui/icons-material';
import { useNavigate, useLocation } from 'react-router-dom';
import { authStore } from '@/stores/authStore';
import { uiStore } from '@/stores/uiStore';
import { toastStore } from '@/stores/toastStore';

const DRAWER_WIDTH = 260;
const DRAWER_WIDTH_COLLAPSED = 70;

interface NavItem {
  label: string;
  icon: ReactNode;
  path: string;
  roles?: string[];
}

const navItems: NavItem[] = [
  { label: 'Дашборд', icon: <DashboardIcon />, path: '/' },
  { label: 'Инспекции', icon: <AssessmentIcon />, path: '/inspections' },
  { label: 'Чек-листы', icon: <ChecklistIcon />, path: '/checklists' },
  { label: 'Площадки', icon: <BusinessIcon />, path: '/platforms' },
  { label: 'Заявки', icon: <AssignmentIcon />, path: '/requests', roles: ['admin'] },
  { label: 'Пользователи', icon: <PeopleIcon />, path: '/users', roles: ['admin'] },
];

function getVisibleNavItems(userRoles: string[]): NavItem[] {
  if (userRoles.length === 0) return navItems;
  return navItems.filter((item) => !item.roles || item.roles.some(r => userRoles.includes(r)));
}

interface AppLayoutProps {
  children: ReactNode;
}

export default function AppLayout({ children }: AppLayoutProps) {
  const navigate = useNavigate();
  const location = useLocation();
  const theme = useTheme();
  const isMobile = useMediaQuery(theme.breakpoints.down('md'));
  const { user, logout } = authStore();
  const { sidebarCollapsed, toggleSidebar } = uiStore();
  const userRoles = user?.roles || [];
  const visibleItems = getVisibleNavItems(userRoles);

  const handleLogout = () => {
    logout();
    navigate('/login');
    toastStore.getState().addToast({ message: 'Вы вышли из системы', type: 'info' });
  };

  const handleNavClick = (path: string) => {
    navigate(path);
    if (isMobile) {
      uiStore.getState().setSidebarCollapsed(true);
    }
  };

  const drawerContent = (
    <>
      <Toolbar>
        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
          <Box
            sx={{
              width: 36,
              height: 36,
              borderRadius: 1,
              background: `linear-gradient(135deg, ${theme.palette.primary.main} 0%, ${theme.palette.primary.dark} 100%)`,
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
            }}
          >
            <Typography variant="h6" sx={{ color: 'white', fontWeight: 700, fontSize: '1rem' }}>
              I
            </Typography>
          </Box>
          {!sidebarCollapsed && (
            <Typography variant="h6" sx={{ fontWeight: 700, color: theme.palette.primary.main }}>
              Inspectra
            </Typography>
          )}
        </Box>
      </Toolbar>
      <Divider />
      <List sx={{ flex: 1 }}>
        {visibleItems.map((item) => {
          const isActive = location.pathname === item.path || location.pathname.startsWith(item.path + '/');
          return (
            <ListItem key={item.path} disablePadding sx={{ display: 'block' }}>
              <ListItemButton
                selected={isActive}
                onClick={() => handleNavClick(item.path)}
                sx={{
                  minHeight: 48,
                  justifyContent: sidebarCollapsed ? 'center' : 'initial',
                  px: 2.5,
                  '&.Mui-selected': {
                    backgroundColor: `${theme.palette.primary.main}15`,
                    '&:hover': {
                      backgroundColor: `${theme.palette.primary.main}25`,
                    },
                  },
                }}
              >
                <ListItemIcon
                  sx={{
                    minWidth: 0,
                    mr: sidebarCollapsed ? 'auto' : 3,
                    justifyContent: 'center',
                    color: isActive ? theme.palette.primary.main : 'inherit',
                  }}
                >
                  {item.icon}
                </ListItemIcon>
                <ListItemText
                  primary={item.label}
                  primaryTypographyProps={{
                    fontSize: '0.875rem',
                    fontWeight: isActive ? 600 : 400,
                  }}
                  sx={{ opacity: sidebarCollapsed ? 0 : 1 }}
                />
              </ListItemButton>
            </ListItem>
          );
        })}
      </List>
      <Divider />
      <List>
        <ListItem disablePadding sx={{ display: 'block' }}>
          <ListItemButton onClick={handleLogout} sx={{ justifyContent: 'center' }}>
            <ListItemIcon sx={{ minWidth: 0, mr: 'auto', justifyContent: 'center' }}>
              <LogoutIcon />
            </ListItemIcon>
            {!sidebarCollapsed && <ListItemText primary="Выход" />}
          </ListItemButton>
        </ListItem>
      </List>
    </>
  );

  return (
    <Box sx={{ display: 'flex', height: '100vh', width: '100vw' }}>
      <MuiAppBar
        position="fixed"
        sx={{
          zIndex: (theme) => theme.zIndex.drawer + 1,
          background: 'white',
          color: theme.palette.text.primary,
          borderBottom: `1px solid ${theme.palette.divider}`,
          boxShadow: 'none',
        }}
      >
        <Toolbar>
          <IconButton
            color="inherit"
            edge="start"
            onClick={toggleSidebar}
            sx={{ mr: 2 }}
          >
            {sidebarCollapsed ? <MenuIcon /> : <ChevronLeftIcon />}
          </IconButton>
          <Typography variant="h6" component="div" sx={{ flexGrow: 1 }}>
            {navItems.find((item) => {
              const path = item.path === '/' ? '/' : item.path;
              return location.pathname === path || location.pathname.startsWith(path + '/');
            })?.label || 'Inspectra'}
          </Typography>
          {user && (
            <Typography variant="body2" sx={{ color: theme.palette.text.secondary }}>
              {user.full_name}
            </Typography>
          )}
        </Toolbar>
      </MuiAppBar>

      <Drawer
        variant={isMobile ? 'temporary' : 'permanent'}
        open={!isMobile && !sidebarCollapsed}
        onClose={toggleSidebar}
        sx={{
          width: sidebarCollapsed ? DRAWER_WIDTH_COLLAPSED : DRAWER_WIDTH,
          flexShrink: 0,
          '& .MuiDrawer-paper': {
            width: sidebarCollapsed ? DRAWER_WIDTH_COLLAPSED : DRAWER_WIDTH,
            boxSizing: 'border-box',
            borderRight: `1px solid ${theme.palette.divider}`,
            background: 'white',
          },
        }}
      >
        {drawerContent}
      </Drawer>

      <Box
        component="main"
        sx={{
          flexGrow: 1,
          minHeight: '100vh',
          pt: 7,
          overflow: 'auto',
          backgroundColor: theme.palette.background.default,
        }}
      >
        <Toolbar />
        <Box sx={{ p: 3 }}>{children}</Box>
      </Box>
    </Box>
  );
}
