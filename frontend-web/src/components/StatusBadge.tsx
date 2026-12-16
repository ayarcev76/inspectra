import { Badge, BadgeProps, alpha } from '@mui/material';
import { CheckCircle, Cancel, Pending, HourglassEmpty, Block } from '@mui/icons-material';

const statusColors: Record<string, string> = {
  active: '#43a047',
  completed: '#2e7d32',
  in_progress: '#f9a825',
  submitted: '#1e88e5',
  draft: '#78909c',
  archived: '#9e9e9e',
  pending: '#78909c',
  scheduled: '#78909c',
  cancelled: '#bdbdbd',
  overdue: '#e53935',
  inactive: '#9e9e9e',
  open: '#e53935',
  resolved: '#43a047',
};

const statusLabels: Record<string, string> = {
  draft: 'Черновик',
  in_progress: 'В процессе',
  completed: 'Завершено',
  submitted: 'Отправлена',
  archived: 'Архив',
};

const statusIcons: Record<string, React.ReactNode> = {
  active: <CheckCircle fontSize="small" />,
  completed: <CheckCircle fontSize="small" />,
  in_progress: <HourglassEmpty fontSize="small" />,
  submitted: <CheckCircle fontSize="small" />,
  draft: <Pending fontSize="small" />,
  archived: <Block fontSize="small" />,
  pending: <Pending fontSize="small" />,
  scheduled: <Pending fontSize="small" />,
  cancelled: <Block fontSize="small" />,
  overdue: <Cancel fontSize="small" />,
  inactive: <Cancel fontSize="small" />,
  open: <Cancel fontSize="small" />,
  resolved: <CheckCircle fontSize="small" />,
};

interface StatusBadgeProps extends Omit<BadgeProps, 'children'> {
  status: string;
  label?: string;
}

export default function StatusBadge({ status, label, ...props }: StatusBadgeProps) {
  const color = statusColors[status] || '#9e9e9e';
  const textLabel = label || statusLabels[status] || status;
  const Icon = statusIcons[status];

  return (
    <Badge
      badgeContent={Icon}
      color="inherit"
      sx={{
        display: 'inline-flex',
        alignItems: 'center',
        gap: 0.75,
        padding: '4px 12px',
        borderRadius: 16,
        backgroundColor: alpha(color, 0.12),
        fontSize: '0.75rem',
        fontWeight: 500,
        color,
        ...props.sx,
      }}
      {...(props as any)}
    >
      {textLabel}
    </Badge>
  );
}
