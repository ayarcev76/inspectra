import { createTheme } from '@mui/material/styles';

// Дизайн-токены: градиентный акцент и радиальные скругления «Новой инспекции»
export const palette = {
  primary: {
    main: '#1976d2',
    light: '#42a5f5',
    dark: '#1565c0',
    contrastText: '#ffffff',
  },
  secondary: {
    main: '#f50057',
    light: '#ff4081',
    dark: '#c51162',
  },
  background: {
    default: '#f5f7fa',
    paper: '#ffffff',
  },
};

export const gradients = {
  primary: 'linear-gradient(135deg, #1e88e5 0%, #1565c0 100%)',
  primaryHover: 'linear-gradient(135deg, #42a5f5 0%, #1e88e5 100%)',
  // Инверсия референса (на скриншоте градиент идёт сверху/больше света):
  banner: 'linear-gradient(135deg, #1565c0 0%, #1e88e5 50%, #42a5f5 100%)',
  success: 'linear-gradient(135deg, #43a047 0%, #2e7d32 100%)',
  warning: 'linear-gradient(135deg, #f9a825 0%, #f57f17 100%)',
  danger: 'linear-gradient(135deg, #ef5350 0%, #d32f2f 100%)',
};

export const shadows = {
  banner: '0 8px 24px rgba(21, 101, 192, 0.30)',
  primaryButton: '0 6px 16px rgba(21, 101, 192, 0.30)',
  primaryButtonHover: '0 8px 20px rgba(21, 101, 192, 0.40)',
  soft: '0 2px 20px rgba(0,0,0,0.08)',
  card: '0 2px 8px rgba(0,0,0,0.08)',
};

const theme = createTheme({
  palette,
  typography: {
    fontFamily: '"Inter", "Roboto", "Helvetica", "Arial", sans-serif',
    h1: { fontWeight: 700 },
    h2: { fontWeight: 700 },
    h3: { fontWeight: 700 },
    h4: { fontWeight: 600 },
    h5: { fontWeight: 600 },
    h6: { fontWeight: 600 },
  },
  shape: {
    borderRadius: 8,
  },
  components: {
    MuiButton: {
      styleOverrides: {
        root: {
          textTransform: 'none',
          borderRadius: 8,
          fontWeight: 600,
        },
      },
    },
    MuiButtonBase: {
      styleOverrides: {
        root: {
          '&.MuiButton-contained.MuiButton-containedPrimary': {
            background: gradients.primary,
            boxShadow: shadows.primaryButton,
            '&:hover': {
              background: gradients.primaryHover,
              boxShadow: shadows.primaryButtonHover,
            },
          },
        },
      },
    },
    MuiPaper: {
      styleOverrides: {
        root: {
          backgroundImage: 'none',
        },
      },
    },
    MuiCard: {
      styleOverrides: {
        root: {
          borderRadius: 12,
          boxShadow: '0 2px 8px rgba(0,0,0,0.08)',
        },
      },
    },
    MuiTextField: {
      styleOverrides: {
        root: {
          '& .MuiOutlinedInput-root': {
            borderRadius: 8,
          },
        },
      },
    },
    MuiChip: {
      styleOverrides: {
        root: {
          fontWeight: 500,
        },
      },
    },
    MuiDialogContent: {
      styleOverrides: {
        root: {
          // MUI по умолчанию убирает padding-top у контента сразу после
          // заголовка; возвращаем отступ до первого поля во всех модалках.
          '.MuiDialogTitle-root + &.MuiDialogContent-root': {
            paddingTop: 24,
          },
        },
      },
    },
  },
});

export default theme;