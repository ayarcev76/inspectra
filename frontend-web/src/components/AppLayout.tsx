import { useState, useEffect, useCallback, ReactNode, useMemo } from 'react';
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
  useMediaQuery,
  useTheme,
  Badge,
  Menu,
  MenuItem,
  Tooltip,
  alpha,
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
  Notifications as NotificationsIcon,
  Person as PersonIcon,
  Schedule as ScheduleIcon,
  Settings as SettingsIcon,
  PhoneAndroid as PhoneAndroidIcon,
  Engineering as EngineeringIcon,
} from '@mui/icons-material';
import { useNavigate, useLocation } from 'react-router-dom';
import { authStore } from '@/stores/authStore';
import { uiStore } from '@/stores/uiStore';
import { toastStore } from '@/stores/toastStore';
import { syncWebPushIfGranted } from '@/push/webPush';
import { useUnreadCount } from '@/hooks/useInbox';

const DRAWER_WIDTH = 256;
const DRAWER_WIDTH_COLLAPSED = 72;

// Время в Москве (UTC+3)
const MOSCOW_TIMEZONE = 'Europe/Moscow';

function formatTime(date: Date): string {
  return new Intl.DateTimeFormat('ru-RU', {
    timeZone: MOSCOW_TIMEZONE,
    hour: '2-digit',
    minute: '2-digit',
    second: '2-digit',
  }).format(date);
}

function formatDate(date: Date): string {
  return new Intl.DateTimeFormat('ru-RU', {
    timeZone: MOSCOW_TIMEZONE,
    day: 'numeric',
    month: 'long',
    year: 'numeric',
  }).format(date);
}

function getDayOfWeek(date: Date): string {
  const days = ['воскресенье', 'понедельник', 'вторник', 'среда', 'четверг', 'пятница', 'суббота'];
  return days[date.getDay()];
}

interface NavItem {
  label: string;
  icon: ReactNode;
  path: string;
  roles?: string[];
}

const navItems: NavItem[] = [
  { label: 'Дашборд', icon: <DashboardIcon />, path: '/' },
  { label: 'Инспекции', icon: <AssessmentIcon />, path: '/inspections' },
  { label: 'Организация', icon: <BusinessIcon />, path: '/organizations' },
  { label: 'Чек-листы', icon: <ChecklistIcon />, path: '/checklists' },
  { label: 'Мобильное приложение', icon: <PhoneAndroidIcon />, path: '/mobile-app' },
];

const adminNavItems: NavItem[] = [
  { label: 'Пользователи', icon: <PeopleIcon />, path: '/users' },
  { label: 'Подрядные организации', icon: <EngineeringIcon />, path: '/contractors' },
  { label: 'Настройки', icon: <SettingsIcon />, path: '/settings' },
];

const inspectorHiddenPaths = ['/organizations', '/checklists'];

export function getVisibleNavItems(userRoles: string[]): NavItem[] {
  // Инспекторам и подрядчикам не показываем разделы «Организация» и «Чек-листы»
  const hideForInspector =
    (userRoles.includes('inspector') || userRoles.includes('contractor')) &&
    !userRoles.includes('admin');
  const visible = hideForInspector
    ? navItems.filter((item) => !inspectorHiddenPaths.includes(item.path))
    : navItems;
  // Админские разделы — только для администраторов
  if (userRoles.includes('admin')) {
    return [...visible, ...adminNavItems];
  }
  return visible;
}

function isActive(currentPath: string, itemPath: string): boolean {
  if (itemPath === '/') return currentPath === '/';
  return currentPath.startsWith(itemPath);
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
  const { sidebarCollapsed, mobileNavOpen, toggleSidebar, setMobileNavOpen } = uiStore();
  // На мобильных меню выдвижное и всегда с подписями; свёрнутый вид — только для десктопа.
  const navCollapsed = !isMobile && sidebarCollapsed;
  const drawerWidth = isMobile
    ? DRAWER_WIDTH
    : sidebarCollapsed
      ? DRAWER_WIDTH_COLLAPSED
      : DRAWER_WIDTH;
  const userRoles = user?.roles || [];
  const visibleItems = getVisibleNavItems(userRoles);

  // Если браузер уже разрешил уведомления, обновляем привязку подписки к пользователю.
  useEffect(() => {
    if (user?.id) {
      void syncWebPushIfGranted();
    }
  }, [user?.id]);

  // Часы
  const [time, setTime] = useState(new Date());
  useEffect(() => {
    const interval = setInterval(() => setTime(new Date()), 1000);
    return () => clearInterval(interval);
  }, []);

  // Уведомления
  const unreadCountQuery = useUnreadCount();
  const unreadCount = unreadCountQuery.data ?? 0;

  // Профиль
  const [profileAnchor, setProfileAnchor] = useState<null | HTMLElement>(null);
  const profileOpen = Boolean(profileAnchor);

  // Аватар пользователя
  const userInitials = useMemo(() => {
    if (!user?.full_name) return '?';
    return user.full_name
      .split(' ')
      .filter(Boolean)
      .map((n) => n.charAt(0).toUpperCase())
      .join('')
      .slice(0, 2);
  }, [user?.full_name]);

  const avatarGradient = `linear-gradient(135deg, ${theme.palette.primary.main} 0%, ${theme.palette.primary.dark} 100%)`;

  const handleLogout = useCallback(() => {
    setProfileAnchor(null);
    logout();
    navigate('/login');
    toastStore.getState().addToast({ message: 'Вы вышли из системы', type: 'info' });
  }, [logout, navigate]);

  const handleProfileClick = useCallback(() => {
    setProfileAnchor(null);
    navigate('/profile');
  }, [navigate]);

  const handleNavClick = useCallback((path: string) => {
    navigate(path);
    if (isMobile) {
      setMobileNavOpen(false);
    }
  }, [navigate, isMobile, setMobileNavOpen]);

  const handleToggleNav = useCallback(() => {
    if (isMobile) {
      setMobileNavOpen(!mobileNavOpen);
    } else {
      toggleSidebar();
    }
  }, [isMobile, mobileNavOpen, setMobileNavOpen, toggleSidebar]);

  const handleCloseNav = useCallback(() => {
    if (isMobile) {
      setMobileNavOpen(false);
    }
  }, [isMobile, setMobileNavOpen]);

  const isNavOpen = isMobile ? mobileNavOpen : !sidebarCollapsed;

  const handleProfileToggle = (event: React.MouseEvent<HTMLElement>) => {
    event.stopPropagation();
    setProfileAnchor(profileOpen ? null : event.currentTarget);
  };

  const dateDisplay = `${getDayOfWeek(time)}, ${formatDate(time)}`;

  const drawerContent = (
    <>
      <Divider />
      <List sx={{ flex: 1, py: 1 }}>
        {visibleItems.map((item) => {
          const active = isActive(location.pathname, item.path);
          return (
            <ListItem key={item.path} disablePadding sx={{ display: 'block', px: 1.5, mb: 0.25 }}>
              <ListItemButton
                selected={active}
                onClick={() => handleNavClick(item.path)}
                sx={{
                  minHeight: 44,
                  justifyContent: navCollapsed ? 'center' : 'initial',
                  px: 1.75,
                  borderRadius: 1.5,
                  '&.Mui-selected': {
                    backgroundColor: alpha(theme.palette.primary.main, 0.1),
                    '&:hover': {
                      backgroundColor: alpha(theme.palette.primary.main, 0.16),
                    },
                  },
                }}
              >
                <ListItemIcon
                  sx={{
                    minWidth: 0,
                    mr: navCollapsed ? 'auto' : 1.5,
                    justifyContent: 'center',
                    color: active ? theme.palette.primary.main : 'text.secondary',
                    fontSize: '1.25rem',
                  }}
                >
                  {item.icon}
                </ListItemIcon>
                <ListItemText
                  primary={item.label}
                  primaryTypographyProps={{
                    fontSize: '0.875rem',
                    fontWeight: active ? 600 : 500,
                    letterSpacing: '0.01em',
                  }}
                  sx={{ opacity: navCollapsed ? 0 : 1 }}
                />
              </ListItemButton>
            </ListItem>
          );
        })}
      </List>
      <Divider />
      <List>
        <ListItem disablePadding sx={{ px: 1.5, mb: 0.5 }}>
          <ListItemButton onClick={handleLogout} sx={{ justifyContent: 'center', borderRadius: 1.5 }}>
            <ListItemIcon sx={{ minWidth: 0, mr: 'auto', justifyContent: 'center' }}>
              <LogoutIcon sx={{ fontSize: '1.25rem' }} />
            </ListItemIcon>
            {!navCollapsed && <ListItemText primary="Выход" />}
          </ListItemButton>
        </ListItem>
      </List>
    </>
  );

  return (
    <Box sx={{ display: 'flex', height: '100vh', width: '100vw', overflow: 'hidden' }}>
      {/* AppBar */}
      <MuiAppBar
        position="fixed"
        sx={{
          zIndex: (theme) => theme.zIndex.drawer + 1,
          background: 'white',
          color: 'text.primary',
          boxShadow: 'none',
          // Тень при скролле добавляется через CSS
        }}
      >
        <Toolbar
          sx={{
            minHeight: 64,
            px: { xs: 2, sm: 3 },
            gap: 2,
          }}
        >
          {/* Left: Burger + Logo */}
          <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5, flexShrink: 0 }}>
            <IconButton
              onClick={handleToggleNav}
              aria-label={isNavOpen ? 'Скрыть меню' : 'Открыть меню'}
              sx={{
                width: 36,
                height: 36,
                p: 0,
                mr: 0.5,
                '&:hover': { backgroundColor: alpha('#0f172a', 0.04) },
              }}
            >
              {isNavOpen ? <ChevronLeftIcon sx={{ fontSize: 20 }} /> : <MenuIcon sx={{ fontSize: 20 }} />}
            </IconButton>

            {/* Логотип */}
            <Box
              sx={{
                display: 'flex',
                alignItems: 'center',
                gap: 1,
                flexShrink: 0,
              }}
            >
              {/* Иконка-щит */}
              <Box
                sx={{
                  width: 56,
                  height: 56,
                  flexShrink: 0,
                  position: 'relative',
                }}
              >
                <svg
                  viewBox="0 0 40 48"
                  fill="none"
                  xmlns="http://www.w3.org/2000/svg"
                  style={{
                    width: '100%',
                    height: '100%',
                    filter: `drop-shadow(0 2px 6px ${alpha(theme.palette.primary.main, 0.3)})`,
                  }}
                >
                  {/* Фон щита */}
                  <path
                    d="M20 2L4 10V24C4 35.1 11.7 45.4 20 47C28.3 45.4 36 35.1 36 24V10L20 2Z"
                    fill={`url(#shieldGrad)`}
                    stroke="white"
                    strokeWidth="1.5"
                  />
                  {/* Галочка */}
                  <path
                    d="M13 24L18 29L28 18"
                    stroke="white"
                    strokeWidth="3"
                    strokeLinecap="round"
                    strokeLinejoin="round"
                  />
                  {/* Градиент */}
                  <defs>
                    <linearGradient id="shieldGrad" x1="4" y1="2" x2="36" y2="47" gradientUnits="userSpaceOnUse">
                      <stop stopColor={theme.palette.primary.main} />
                      <stop offset="1" stopColor={theme.palette.primary.dark} />
                    </linearGradient>
                  </defs>
                </svg>
              </Box>

              {/* Текст */}
              <Box>
                <Typography
                  variant="h6"
                  sx={{
                    fontWeight: 800,
                    color: '#0f172a',
                    fontSize: '2.0rem',
                    letterSpacing: '-0.03em',
                    lineHeight: 1.1,
                    fontFamily: "'Manrope', sans-serif",
                    display: { xs: 'none', lg: 'block' },
                  }}
                >
                  Инспектра
                </Typography>
                <Typography
                  variant="caption"
                  sx={{
                    color: '#64748b',
                    fontSize: '0.65rem',
                    fontWeight: 500,
                    letterSpacing: '0.01em',
                    lineHeight: 1.2,
                    display: { xs: 'none', lg: 'block' },
                    maxWidth: 200,
                  }}
                >
                  Система инспекций производственной безопасности
                </Typography>
              </Box>
            </Box>
          </Box>

          {/* Center: spacer (page title removed, it's in the menu) */}
          <Box sx={{ flexGrow: 1 }} />

          {/* Right: Clock + Notifications + User */}
          <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.75, flexShrink: 0 }}>
            {/* Clock */}
            <Tooltip title={dateDisplay}>
              <Box
                sx={{
                  display: { xs: 'none', sm: 'flex' },
                  alignItems: 'center',
                  gap: 0.5,
                  px: 1.25,
                  py: 0.5,
                  borderRadius: 1.5,
                  backgroundColor: '#f8fafc',
                  border: '1px solid #e2e8f0',
                }}
              >
                <ScheduleIcon sx={{ fontSize: 16, color: '#64748b' }} />
                <Typography
                  variant="body2"
                  sx={{
                    fontWeight: 600,
                    color: '#475569',
                    fontSize: '0.8rem',
                    fontVariantNumeric: 'tabular-nums',
                    fontFamily: "'Manrope', monospace",
                  }}
                >
                  {formatTime(time)}
                </Typography>
              </Box>
            </Tooltip>

            {/* Notifications */}
            <Tooltip title="Уведомления">
              <IconButton
                onClick={() => navigate('/notifications')}
                sx={{
                  width: 40,
                  height: 40,
                  '&:hover': { backgroundColor: alpha('#0f172a', 0.04) },
                }}
              >
                <Badge
                  badgeContent={unreadCount}
                  max={99}
                  invisible={unreadCount === 0}
                  color="error"
                  sx={{
                    '& .MuiBadge-badge': {
                      fontSize: '0.6rem',
                      height: 16,
                      width: 16,
                      borderRadius: '50%',
                    },
                  }}
                >
                  <NotificationsIcon sx={{ fontSize: 20, color: '#475569' }} />
                </Badge>
              </IconButton>
            </Tooltip>

            {/* User Profile */}
            <Tooltip title="Личный кабинет">
              <Box
                onClick={handleProfileToggle}
                sx={{
                  display: 'flex',
                  alignItems: 'center',
                  gap: 1,
                  px: 1.5,
                  py: 0.5,
                  borderRadius: 2.5,
                  border: '1.5px solid #e2e8f0',
                  backgroundColor: 'white',
                  cursor: 'pointer',
                  transition: 'all 0.2s',
                  '&:hover': {
                    backgroundColor: alpha('#0f172a', 0.03),
                    borderColor: theme.palette.primary.main,
                    boxShadow: `0 0 0 2px ${alpha(theme.palette.primary.main, 0.1)}`,
                  },
                }}
              >
                {/* Photo or Placeholder */}
                <Box
                  sx={{
                    width: 40,
                    height: 40,
                    borderRadius: '50%',
                    background: avatarGradient,
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    flexShrink: 0,
                    border: '2px solid white',
                    boxShadow: `0 2px 6px ${alpha(theme.palette.primary.main, 0.25)}`,
                    overflow: 'hidden',
                  }}
                >
                  {(user as any)?.photo ? (
                    <Box
                      component="img"
                      src={(user as any).photo}
                      alt={user?.full_name ?? ''}
                      sx={{
                        width: '100%',
                        height: '100%',
                        objectFit: 'cover',
                      }}
                    />
                  ) : (
                    <Box
                      sx={{
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                        width: '100%',
                        height: '100%',
                      }}
                    >
                      <Typography
                        variant="body2"
                        sx={{
                          fontWeight: 700,
                          color: 'white',
                          fontSize: '1.05rem',
                          lineHeight: 1,
                          fontFamily: "'Manrope', sans-serif",
                        }}
                      >
                        {userInitials}
                      </Typography>
                    </Box>
                  )}
                </Box>

                {/* Full Name */}
                <Typography
                  variant="body2"
                  sx={{
                    fontWeight: 600,
                    color: '#0f172a',
                    fontSize: '0.875rem',
                    fontFamily: "'Manrope', sans-serif",
                    whiteSpace: 'nowrap',
                    overflow: 'hidden',
                    textOverflow: 'ellipsis',
                    lineHeight: 1.2,
                  }}
                >
                  {user?.full_name || 'Пользователь'}
                </Typography>

                {/* Chevron down */}
                <ChevronLeftIcon
                  sx={{
                    fontSize: 16,
                    color: '#94a3b8',
                    transform: 'rotate(270deg)',
                    flexShrink: 0,
                  }}
                />
              </Box>
            </Tooltip>

            {/* Profile Menu */}
            <Menu
              anchorEl={profileAnchor}
              open={profileOpen}
              onClose={() => setProfileAnchor(null)}
              anchorOrigin={{ vertical: 'bottom', horizontal: 'right' }}
              transformOrigin={{ vertical: 'top', horizontal: 'right' }}
              PaperProps={{
                elevation: 1,
                sx: {
                  mt: 1,
                  minWidth: 200,
                  borderRadius: 2,
                  border: '1px solid #e2e8f0',
                  boxShadow: '0 4px 16px rgba(0,0,0,0.08)',
                  overflow: 'visible',
                },
              }}
            >
              <Box sx={{ px: 2, py: 1.5, borderBottom: '1px solid #f1f5f9' }}>
                <Typography variant="body2" sx={{ fontWeight: 600, color: '#0f172a' }}>
                  {user?.full_name}
                </Typography>
                <Typography variant="caption" sx={{ color: '#64748b' }}>
                  {user?.email}
                </Typography>
              </Box>
              <MenuItem onClick={handleProfileClick} sx={{ gap: 1 }}>
                <PersonIcon sx={{ fontSize: 18, color: '#64748b' }} />
                <Typography variant="body2" sx={{ fontWeight: 500 }}>Личный кабинет</Typography>
              </MenuItem>
              <Divider />
              <MenuItem onClick={handleLogout} sx={{ gap: 1 }}>
                <LogoutIcon sx={{ fontSize: 18, color: '#ef4444' }} />
                <Typography variant="body2" sx={{ fontWeight: 500, color: '#ef4444' }}>Выйти</Typography>
              </MenuItem>
            </Menu>
          </Box>
        </Toolbar>
      </MuiAppBar>

      {/* Drawer */}
      <Drawer
        variant={isMobile ? 'temporary' : 'permanent'}
        open={isNavOpen}
        onClose={handleCloseNav}
        ModalProps={{ keepMounted: false }}
        sx={{
          width: drawerWidth,
          flexShrink: 0,
          '& .MuiDrawer-paper': {
            width: drawerWidth,
            boxSizing: 'border-box',
            pt: 7,
            background: 'white',
          },
        }}
      >
        {drawerContent}
      </Drawer>

      {/* Main content */}
      <Box
        component="main"
        sx={{
          flexGrow: 1,
          minHeight: '100vh',
          overflow: 'auto',
          backgroundColor: '#f8fafc',
        }}
      >
        <Toolbar />
        <Box sx={{ px: { xs: 2, sm: 3 }, pt: 0, pb: { xs: 2, sm: 3 }, maxWidth: 1400, mx: 'auto' }}>
          {children}
        </Box>
      </Box>
    </Box>
  );
}
