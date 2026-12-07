/// User authorization role resolved upon authentication.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum UserRole {
    Operator,
    Administrator,
}

/// Initial workspace destination after successful login.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum RouteTarget {
    LiveView,
    Dashboard,
}

impl RouteTarget {
    pub fn as_route_id(&self) -> &'static str {
        match self {
            Self::LiveView => "live_view",
            Self::Dashboard => "dashboard",
        }
    }

    pub fn display_title(&self) -> &'static str {
        match self {
            Self::LiveView => "Live View Pemantauan",
            Self::Dashboard => "Dashboard Operasional",
        }
    }
}

/// Validated login input ready for repository verification.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LoginCredentials {
    username: String,
    password: String,
    remember_session: bool,
}

/// Per-field validation messages shown inline beneath form inputs.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct FieldValidation {
    pub username_error: Option<&'static str>,
    pub password_error: Option<&'static str>,
}

impl FieldValidation {
    pub fn is_valid(&self) -> bool {
        self.username_error.is_none() && self.password_error.is_none()
    }
}

impl LoginCredentials {
    /// Trims username and ensures both credential fields are non-empty.
    pub fn validate(
        raw_username: &str,
        raw_password: &str,
        remember_session: bool,
    ) -> Result<Self, FieldValidation> {
        let username = raw_username.trim();
        let validation = FieldValidation {
            username_error: username.is_empty().then_some("Username wajib diisi"),
            password_error: raw_password.is_empty().then_some("Kata sandi wajib diisi"),
        };

        if !validation.is_valid() {
            return Err(validation);
        }

        Ok(Self {
            username: username.to_string(),
            password: raw_password.to_string(),
            remember_session,
        })
    }

    pub fn username(&self) -> &str {
        &self.username
    }

    pub fn password(&self) -> &str {
        &self.password
    }

    pub fn remember_session(&self) -> bool {
        self.remember_session
    }
}

/// Authenticated user session returned to the presentation layer.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AuthSession {
    pub username: String,
    pub role: UserRole,
    pub target_route: RouteTarget,
    pub remember_session: bool,
}

/// Domain authentication errors mapped to field or banner feedback.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum AuthFailure {
    Validation(FieldValidation),
    InvalidCredentials { remaining_attempts: u8 },
    AccountLocked,
}

impl AuthFailure {
    pub fn banner_message(&self) -> Option<String> {
        match self {
            Self::Validation(_) => None,
            Self::InvalidCredentials { remaining_attempts } => Some(format!(
                "Username atau kata sandi tidak sesuai. Sisa percobaan: {remaining_attempts} kali."
            )),
            Self::AccountLocked => Some(
                "Akun dikunci sementara setelah beberapa kali percobaan gagal. Hubungi Administrator atau coba lagi dalam 15 menit."
                    .to_string(),
            ),
        }
    }
}

/// Tracks consecutive failed logins and enforces temporary lockout.
#[derive(Debug, Clone)]
pub struct LockoutPolicy {
    remaining_attempts: u8,
    max_attempts: u8,
}

impl LockoutPolicy {
    pub const DEFAULT_MAX_ATTEMPTS: u8 = 5;

    pub fn new(max_attempts: u8) -> Self {
        Self {
            remaining_attempts: max_attempts,
            max_attempts,
        }
    }

    pub fn is_locked(&self) -> bool {
        self.remaining_attempts == 0
    }

    pub fn record_failure(&mut self) -> AuthFailure {
        self.remaining_attempts = self.remaining_attempts.saturating_sub(1);
        if self.is_locked() {
            AuthFailure::AccountLocked
        } else {
            AuthFailure::InvalidCredentials {
                remaining_attempts: self.remaining_attempts,
            }
        }
    }

    pub fn reset(&mut self) {
        self.remaining_attempts = self.max_attempts;
    }
}

impl Default for LockoutPolicy {
    fn default() -> Self {
        Self::new(Self::DEFAULT_MAX_ATTEMPTS)
    }
}

/// Maps username pattern to role and post-login route target.
pub fn resolve_role_and_route(username: &str) -> (UserRole, RouteTarget) {
    let lower = username.to_lowercase();
    if lower.contains("operator") || lower.contains("sari") {
        (UserRole::Operator, RouteTarget::LiveView)
    } else {
        (UserRole::Administrator, RouteTarget::Dashboard)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rejects_empty_fields() {
        let err = LoginCredentials::validate("   ", "", false).unwrap_err();
        assert_eq!(err.username_error, Some("Username wajib diisi"));
        assert_eq!(err.password_error, Some("Kata sandi wajib diisi"));
    }

    #[test]
    fn locks_after_five_failed_attempts() {
        let mut policy = LockoutPolicy::default();
        for expected_remaining in (1..=4).rev() {
            assert_eq!(
                policy.record_failure(),
                AuthFailure::InvalidCredentials {
                    remaining_attempts: expected_remaining
                }
            );
            assert!(!policy.is_locked());
        }
        assert_eq!(policy.record_failure(), AuthFailure::AccountLocked);
        assert!(policy.is_locked());
    }

    #[test]
    fn routes_operator_to_live_view_and_admin_to_dashboard() {
        assert_eq!(
            resolve_role_and_route("sari.operator@vms.internal"),
            (UserRole::Operator, RouteTarget::LiveView)
        );
        assert_eq!(
            resolve_role_and_route("admin@vms.internal"),
            (UserRole::Administrator, RouteTarget::Dashboard)
        );
    }
}
