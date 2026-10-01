// Basic browser-side helpers. Server-side validation remains authoritative.

function isNotEmpty(value) {
    return value !== null && value.trim().length > 0;
}

function isValidEmail(value) {
    var pattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    return pattern.test(value);
}
