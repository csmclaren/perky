use std::{
    sync::{Arc, Mutex},
    time::{Duration, Instant},
};

pub fn throttle<F: 'static + FnMut(Args) + Send, Args: 'static + Send>(
    mut function: F,
    min_duration: Duration,
) -> impl FnMut(Args, bool) -> bool + 'static + Send {
    let previous = Arc::new(Mutex::new(Instant::now() - min_duration));
    move |args: Args, force: bool| match previous.lock() {
        Ok(mut previous_guard) => {
            let now = Instant::now();
            let elapsed_duration = now.duration_since(*previous_guard);
            if force || elapsed_duration >= min_duration {
                *previous_guard = now;
                function(args);
                true
            } else {
                false
            }
        }
        Err(_) => false,
    }
}
