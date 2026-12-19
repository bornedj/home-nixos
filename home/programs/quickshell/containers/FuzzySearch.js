.pragma library

function search(value, query) {
    if (query.length === 0) return true;
    const index = value.toLowerCase().indexOf(query[0].toLowerCase());
    if (index === -1) return false;
    return search(value.slice(index+1), query.slice(1));
}
