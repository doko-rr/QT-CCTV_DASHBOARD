use core::pin::Pin;
use std::sync::{Arc, Mutex};

use cxx_qt::{CxxQtType, Threading};
use cxx_qt_lib::QString;

use crate::domain::auth::AuthFailure;
use crate::services::auth_repository::MockAuthRepository;
use crate::services::auth_service::AuthService;

#[cxx_qt::bridge]
pub mod qobject {
    unsafe extern "C++" {
        include!("cxx-qt-lib/qstring.h");
        type QString = cxx_qt_lib::QString;
    }

    unsafe extern "RustQt" {
        #[qobject]
        #[qml_element]
        #[qproperty(bool, is_loading)]
        #[qproperty(bool, is_locked)]
        #[qproperty(QString, session_notice_message)]
        #[qproperty(QString, username_error)]
        #[qproperty(QString, password_error)]
        #[qproperty(QString, auth_error_message)]
        #[qproperty(QString, submit_button_label)]
        type AuthController = super::AuthControllerRust;

        #[qinvokable]
        fn submit_login(
            self: Pin<&mut AuthController>,
            username: QString,
            password: QString,
            remember_me: bool,
        );

        #[qinvokable]
        fn clear_username_error(self: Pin<&mut AuthController>);

        #[qinvokable]
        fn clear_password_error(self: Pin<&mut AuthController>);

        #[qinvokable]
        fn reset_for_logout(self: Pin<&mut AuthController>);

        #[qsignal]
        fn login_succeeded(
            self: Pin<&mut AuthController>,
            route_id: QString,
            route_title: QString,
            username: QString,
        );
    }

    impl cxx_qt::Threading for AuthController {}
}

pub struct AuthControllerRust {
    is_loading: bool,
    is_locked: bool,
    session_notice_message: QString,
    username_error: QString,
    password_error: QString,
    auth_error_message: QString,
    submit_button_label: QString,
    auth_service: Arc<Mutex<AuthService<MockAuthRepository>>>,
}

impl Default for AuthControllerRust {
    fn default() -> Self {
        Self {
            is_loading: false,
            is_locked: false,
            session_notice_message: QString::from(
                "Sesi Anda telah berakhir karena tidak ada aktivitas. Silakan masuk kembali.",
            ),
            username_error: QString::default(),
            password_error: QString::default(),
            auth_error_message: QString::default(),
            submit_button_label: QString::from("Masuk"),
            auth_service: Arc::new(Mutex::new(AuthService::new(MockAuthRepository::default()))),
        }
    }
}

impl qobject::AuthController {
    pub fn clear_username_error(self: Pin<&mut Self>) {
        if !self.username_error().is_empty() {
            self.set_username_error(QString::default());
        }
    }

    pub fn clear_password_error(self: Pin<&mut Self>) {
        if !self.password_error().is_empty() {
            self.set_password_error(QString::default());
        }
    }

    pub fn reset_for_logout(mut self: Pin<&mut Self>) {
        if let Ok(mut service) = self.rust().auth_service.lock() {
            service.reset_session_state();
        }
        self.as_mut().set_is_loading(false);
        self.as_mut().set_is_locked(false);
        self.as_mut()
            .set_session_notice_message(QString::from("Anda telah keluar dari sistem."));
        self.as_mut().set_username_error(QString::default());
        self.as_mut().set_password_error(QString::default());
        self.as_mut().set_auth_error_message(QString::default());
        self.as_mut().set_submit_button_label(QString::from("Masuk"));
    }

    pub fn submit_login(
        mut self: Pin<&mut Self>,
        username: QString,
        password: QString,
        remember_me: bool,
    ) {
        if *self.is_loading() || *self.is_locked() {
            return;
        }

        let raw_username = username.to_string();
        let raw_password = password.to_string();

        let validation_result = {
            let service = self
                .rust()
                .auth_service
                .lock()
                .expect("AuthService mutex poisoned");
            service.validate_before_submit(&raw_username, &raw_password, remember_me)
        };

        let credentials = match validation_result {
            Ok(creds) => {
                self.as_mut().set_username_error(QString::default());
                self.as_mut().set_password_error(QString::default());
                creds
            }
            Err(failure) => {
                self.apply_failure(failure);
                return;
            }
        };

        self.as_mut().set_is_loading(true);
        self.as_mut()
            .set_submit_button_label(QString::from("Memverifikasi..."));

        let service_handle = Arc::clone(&self.rust().auth_service);
        let qt_thread = self.qt_thread();

        // Offload credential verification so the Qt UI thread remains responsive.
        std::thread::spawn(move || {
            let outcome = {
                let mut service = service_handle.lock().expect("AuthService mutex poisoned");
                service.authenticate(&credentials)
            };

            let _ = qt_thread.queue(move |mut qobject| match outcome {
                Ok(session) => {
                    qobject.as_mut().set_is_loading(false);
                    qobject.as_mut().set_auth_error_message(QString::default());
                    qobject
                        .as_mut()
                        .set_submit_button_label(QString::from("Masuk"));
                    qobject.as_mut().login_succeeded(
                        QString::from(session.target_route.as_route_id()),
                        QString::from(session.target_route.display_title()),
                        QString::from(session.username.as_str()),
                    );
                }
                Err(failure) => qobject.as_mut().apply_failure(failure),
            });
        });
    }

    fn apply_failure(mut self: Pin<&mut Self>, failure: AuthFailure) {
        match failure {
            AuthFailure::Validation(field_errors) => {
                self.as_mut().set_username_error(QString::from(
                    field_errors.username_error.unwrap_or_default(),
                ));
                self.as_mut().set_password_error(QString::from(
                    field_errors.password_error.unwrap_or_default(),
                ));
            }
            AuthFailure::InvalidCredentials { .. } => {
                self.as_mut().set_session_notice_message(QString::default());
                if let Some(msg) = failure.banner_message() {
                    self.as_mut()
                        .set_auth_error_message(QString::from(msg.as_str()));
                }
                self.as_mut().set_is_loading(false);
                self.as_mut().set_submit_button_label(QString::from("Masuk"));
            }
            AuthFailure::AccountLocked => {
                self.as_mut().set_session_notice_message(QString::default());
                if let Some(msg) = failure.banner_message() {
                    self.as_mut()
                        .set_auth_error_message(QString::from(msg.as_str()));
                }
                self.as_mut().set_is_locked(true);
                self.as_mut().set_is_loading(false);
                self.as_mut()
                    .set_submit_button_label(QString::from("Akun Dikunci"));
            }
        }
    }
}
