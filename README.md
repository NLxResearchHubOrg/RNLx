# rnlx: R Interface to the NLX Research Hub v2 API

The `rnlx` package provides a clean, idiomatic, lightweight interface to the **NLX Research Hub v2 API** using modern R6 object-oriented patterns. Built on top of `httr2` and `jsonlite`, it bypasses heavy validation systems to drop parsed endpoints and multi-tiered query arrays directly into tidy `tibble` data frames.

## Features

* **R6 Object-Oriented Client**: Maintain an authorized connection session with simple, reusable class methods.
* **Direct Tibble Outputs**: Seamlessly flattens complex, uneven nested JSON properties from the job listings endpoint.
* **Asynchronous Queue Management**: Built-in state-polling and automated file-download pipelines stream data export pipelines directly to local disk arrays safely without spiking memory overhead.

---

## Installation

Before using `rnlx`, ensure you have the required operational package dependencies installed:

```R
install.packages(c("R6", "httr2", "jsonlite", "tibble", "readr", "dplyr"))

```

To load the client code into an ongoing analytical environment workspace:

```R
# Install remotes if needed
install.packages("remotes")

# Install RNLx from GitHub
remotes::install_github("NLxResearchHubOrg/RNLx")
```

or 

```R
install.packages("devtools")
devtools::install_github("NLxResearchHubOrg/RNLx")
```

---

## Quick Start

```R
library(dplyr)
library(tibble)

# Initialize the client with your access credentials
client <- RNLxV2$new(api_key = "your_secret_api_key")

# -------------------------------------------------------------------------
# 1. Fetching jobs immediately into a tidy tibble
# -------------------------------------------------------------------------
jobs_response <- client$get_jobs(start_date = "2026-01-01", state = "CA")

# View parsed tabular results safely
print(jobs_response$data) 


# -------------------------------------------------------------------------
# 2. Async tracking, queue polling, and automated disk asset download
# -------------------------------------------------------------------------
# Dispatches a high-volume background extraction worker task
report_task <- client$create_async_job_report(start_date = "2026-01-01", state = "NY")

# Blocks and routinely prints pipeline execution metadata states, then streams the CSV to disk
df_report <- client$download_report(
  uuid = report_task$uuid, 
  filename = "ny_historical_report.csv", 
  return_df = TRUE
)

# Inspect the loaded data frame
glimpse(df_report)

```

---

## Class Architecture Overview

### Methods Provided

| Method Signature | Return Shape | Functional Context Description |
| --- | --- | --- |
| `$new(api_key)` | `R6Client` | Mounts structural HTTP protocol authentication authorization parameters. |
| `$get_jobs(...)` | `list(data = tibble, ...)` | Queries synchronous historical tracking arrays. |
| `$get_async_job_reports(...)` | `list` | Reviews global profile processing tasks currently queued in systemic workflows. |
| `$get_async_job_report(id)` | `list` | Inspects current processing runtime metrics on a targeted UUID tracking index. |
| `$create_async_job_report(...)` | `list` | Dispatches complex data-filtering extraction parameters to compilation queues. |
| `$download_report(uuid, ...)` | `tibble` or `NULL` | Automated status checkpoint loop tracker that streams finalized assets down onto disk storage. |

### Parameter Behavior Conventions

* Unspecified query filters default to `NULL` internally, automatically signaling `rnlx` to strip them cleanly out of request payloads before compilation.
* Omitted explicit end-date metrics automatically default to a baseline fallback window exactly **30 days** past your declared parameter `start_date`.
