use std::io::{self, IsTerminal};

use termcolor::{ColorChoice, WriteColor};

pub trait WriteStyled {
    fn write_styled(&self, writer: &mut dyn WriteColor) -> io::Result<()>;
}

pub enum StylePolicy {
    Auto,
    Off,
    On,
}

impl StylePolicy {
    pub fn color_choice(&self, stream: &impl IsTerminal) -> ColorChoice {
        use StylePolicy::*;
        match self {
            Auto if stream.is_terminal() => ColorChoice::Auto,
            On => ColorChoice::Always,
            _ => ColorChoice::Never,
        }
    }
}
