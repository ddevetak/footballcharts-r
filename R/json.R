# Internal RFC-8259 JSON parser in pure base R (zero external dependencies).

.fc_parse_json <- function(txt) {
  chars <- strsplit(enc2utf8(txt), "", fixed = TRUE)[[1]]
  n <- length(chars)
  pos <- 1L

  skip_ws <- function() {
    while (pos <= n && chars[pos] %in% c(" ", "\t", "\r", "\n")) {
      pos <<- pos + 1L
    }
  }

  parse_string <- function() {
    pos <<- pos + 1L # skip opening quote
    out <- character()
    start <- pos
    while (pos <= n) {
      ch <- chars[pos]
      if (ch == "\"") {
        if (pos > start) out <- c(out, paste(chars[start:(pos - 1L)], collapse = ""))
        pos <<- pos + 1L
        return(paste(out, collapse = ""))
      }
      if (ch == "\\") {
        if (pos > start) out <- c(out, paste(chars[start:(pos - 1L)], collapse = ""))
        pos <<- pos + 1L
        esc <- chars[pos]
        if (esc == "u" && pos + 4L <= n) {
          hex <- paste(chars[(pos + 1L):(pos + 4L)], collapse = "")
          code <- strtoi(hex, base = 16L)
          out <- c(out, intToUtf8(code))
          pos <<- pos + 5L
        } else {
          mapped <- switch(
            esc,
            "\"" = "\"",
            "\\" = "\\",
            "/" = "/",
            "b" = "\b",
            "f" = "\f",
            "n" = "\n",
            "r" = "\r",
            "t" = "\t",
            esc
          )
          out <- c(out, mapped)
          pos <<- pos + 1L
        }
        start <- pos
      } else {
        pos <<- pos + 1L
      }
    }
    stop("Unterminated JSON string", call. = FALSE)
  }

  parse_value <- function() {
    skip_ws()
    if (pos > n) stop("Unexpected end of JSON input", call. = FALSE)
    ch <- chars[pos]
    if (ch == "\"") return(parse_string())
    if (ch == "{") {
      pos <<- pos + 1L
      skip_ws()
      obj <- list()
      nms <- character()
      if (pos <= n && chars[pos] == "}") {
        pos <<- pos + 1L
        names(obj) <- nms
        return(obj)
      }
      repeat {
        skip_ws()
        key <- parse_string()
        skip_ws()
        if (pos > n || chars[pos] != ":") stop("Expected ':' in JSON object", call. = FALSE)
        pos <<- pos + 1L
        val <- parse_value()
        idx <- length(obj) + 1L
        obj[idx] <- list(val)
        nms[idx] <- key
        skip_ws()
        if (pos <= n && chars[pos] == ",") {
          pos <<- pos + 1L
          next
        }
        if (pos <= n && chars[pos] == "}") {
          pos <<- pos + 1L
          names(obj) <- nms
          return(obj)
        }
        stop("Expected ',' or '}' in JSON object", call. = FALSE)
      }
    }
    if (ch == "[") {
      pos <<- pos + 1L
      skip_ws()
      arr <- list()
      if (pos <= n && chars[pos] == "]") {
        pos <<- pos + 1L
        return(arr)
      }
      repeat {
        val <- parse_value()
        arr[length(arr) + 1L] <- list(val)
        skip_ws()
        if (pos <= n && chars[pos] == ",") {
          pos <<- pos + 1L
          next
        }
        if (pos <= n && chars[pos] == "]") {
          pos <<- pos + 1L
          return(arr)
        }
        stop("Expected ',' or ']' in JSON array", call. = FALSE)
      }
    }
    if (ch == "t" && pos + 3L <= n && paste(chars[pos:(pos + 3L)], collapse = "") == "true") {
      pos <<- pos + 4L
      return(TRUE)
    }
    if (ch == "f" && pos + 4L <= n && paste(chars[pos:(pos + 4L)], collapse = "") == "false") {
      pos <<- pos + 5L
      return(FALSE)
    }
    if (ch == "n" && pos + 3L <= n && paste(chars[pos:(pos + 3L)], collapse = "") == "null") {
      pos <<- pos + 4L
      return(NULL)
    }
    start <- pos
    while (pos <= n && chars[pos] %in% c("-", "+", "0", "1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "e", "E")) {
      pos <<- pos + 1L
    }
    if (pos == start) stop(sprintf("Unexpected token '%s' in JSON", ch), call. = FALSE)
    num_str <- paste(chars[start:(pos - 1L)], collapse = "")
    as.numeric(num_str)
  }

  res <- parse_value()
  res
}
