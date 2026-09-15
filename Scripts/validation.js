// Owner: shared - each member adds client-side validation helpers for their
// own forms here (e.g., email format check, password match check).
// This is a starting placeholder only.

function isNotEmpty(value) {
    return value !== null && value.trim().length > 0;
}

function isValidEmail(value) {
    var pattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    return pattern.test(value);
}
