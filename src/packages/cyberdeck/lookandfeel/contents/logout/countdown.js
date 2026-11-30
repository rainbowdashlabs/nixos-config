.pragma library

/**
  Shared between the logout dialogs of all screens, so a key press on one screen stops the
  countdown on every screen.
*/
var stops = [];

/**
  Registers a callback that stops one dialog's countdown.
*/
function onStop(callback) {
    stops.push(callback);
}

/**
  Stops the countdown of every dialog.
*/
function stopAll() {
    stops.forEach(function (stop) {
        if (stop)
            stop();
    });
}
