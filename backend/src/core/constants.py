from enum import Enum

class UserRole(str, Enum):
    ADMIN = "admin"
    INSPECTOR = "inspector"
    COORDINATOR = "coordinator"
    SCHEDULER = "scheduler"

class ChecklistType(str, Enum):
    REPAIR = "repair"
    HOT_WORK = "hot_work"
    WORK_AT_HEIGHT = "work_at_height"
    GAS_DANGEROUS = "gas_dangerous"
    EARTH_WORK = "earth_work"
    LIFTING = "lifting"
    ELECTRICAL = "electrical"
    WORKSPACE = "workspace"

class InspectionStatus(str, Enum):
    DRAFT = "draft"
    IN_PROGRESS = "in_progress"
    COMPLETED = "completed"
    SUBMITTED = "submitted"
    ARCHIVED = "archived"

class AnswerStatus(str, Enum):
    PASS = "pass"
    FAIL = "fail"
    NA = "na"

class NAType(str, Enum):
    NOT_REQUIRED = "not_required"
    NO_DATA = "no_data"

class AssignmentStatus(str, Enum):
    PLANNED = "planned"
    IN_PROGRESS = "in_progress"
    COMPLETED = "completed"
    CANCELLED = "cancelled"

class InspectionSource(str, Enum):
    WEB = "web"
    MOBILE = "mobile"
    API = "api"


class UserScopeLevel(str, Enum):
    ADMIN = "admin"
    ORGANIZATION = "organization"
    ENTERPRISE = "enterprise"
    DEPARTMENT = "department"
