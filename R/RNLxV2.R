library(R6)
library(httr2)
library(jsonlite)
library(tibble)
library(readr)
library(dplyr)

RNLxV2 <- R6Class("RNLxV2",
                  public = list(
                    base_url = "https://api.nlxresearchhub.org/v2",
                    headers = NULL,

                    #' @description Initialize the API client
                    #' @param api_key String. Your NLX API key.
                    initialize = function(api_key) {
                      self$headers <- list(
                        "X-API-KEY" = api_key,
                        "Content-Type" = "application/json"
                      )
                    },

                    #' @description Fetches job listings within a specified date range
                    get_jobs = function(start_date,
                                        end_date = NULL,
                                        ordering = NULL,
                                        state = NULL,
                                        naics_code = NULL,
                                        zipcode = NULL,
                                        zipcode_radius = NULL,
                                        employer = NULL,
                                        city = NULL,
                                        job_title = NULL,
                                        expired = "not_expired",
                                        onet_code = NULL,
                                        onet_code_25 = NULL,
                                        cip_code = NULL,
                                        moc_code = NULL,
                                        rapids_code = NULL,
                                        fein = NULL,
                                        page_size = 50,
                                        cursor = NULL) {

                      formatted_start <- private$.format_date(start_date)
                      formatted_end <- if (!is.null(end_date)) private$.format_date(end_date) else ""
                      if (formatted_end == "") {
                        formatted_end <- private$.get_next_30_days(formatted_start)
                      }

                      query_params <- list(
                        ordering = ordering, state = state, naics_code = naics_code,
                        zipcode = zipcode, zipcode_radius = zipcode_radius, employer = employer,
                        city = city, job_title = job_title, expired = expired,
                        onet_code = onet_code, onet_code_25 = onet_code_25, cip_code = cip_code,
                        moc_code = moc_code, rapids_code = rapids_code, fein = fein,
                        page_size = page_size, cursor = cursor
                      )

                      query_params <- private$.clean_params(query_params)

                      url <- paste0(self$base_url, "/api/jobs/", formatted_start, "/", formatted_end)

                      req <- request(url) %>%
                        req_headers(!!!self$headers) %>%
                        req_url_query(!!!query_params)

                      resp <- private$.execute_req(req, success_code = 200)
                      r_json <- resp_body_json(resp)

                      if (is.null(r_json$data) || length(r_json$data) == 0) {
                        data_tibble <- tibble::tibble()
                      } else {
                        raw_json_string <- jsonlite::toJSON(r_json$data, auto_unbox = TRUE)
                        parsed_df <- jsonlite::fromJSON(raw_json_string, simplifyDataFrame = TRUE)
                        data_tibble <- tibble::as_tibble(parsed_df)
                      }

                      return(list(
                        `_next` = r_json$`next`,
                        `_previous` = r_json$previous,
                        data = data_tibble
                      ))
                    },

                    #' @description Retrieves a paginated collection of historical background export tasks
                    get_async_job_reports = function(status = NULL, page = 1, page_size = 50) {
                      url <- paste0(self$base_url, "/api/async/jobs")

                      query_params <- list(status = status, page = page, page_size = page_size)
                      query_params <- private$.clean_params(query_params)

                      req <- request(url) %>%
                        req_headers(!!!self$headers) %>%
                        req_url_query(!!!query_params)

                      resp <- private$.execute_req(req, success_code = 200)
                      return(resp_body_json(resp))
                    },

                    #' @description Retrieves execution state and metadata profile of a specific task
                    get_async_job_report = function(id) {
                      url <- paste0(self$base_url, "/api/async/jobs/", id)

                      req <- request(url) %>% req_headers(!!!self$headers)
                      resp <- private$.execute_req(req, success_code = 200)

                      return(resp_body_json(resp))
                    },

                    #' @description Submits a complex query to compile a long-running data export file asynchronously
                    create_async_job_report = function(start_date,
                                                       end_date = NULL,
                                                       ordering = "-created_date",
                                                       state = NULL,
                                                       naics_code = NULL,
                                                       zipcode = NULL,
                                                       zipcode_radius = NULL,
                                                       employer = NULL,
                                                       city = NULL,
                                                       job_title = NULL,
                                                       expired = "not_expired",
                                                       onet_code = NULL,
                                                       onet_code_25 = NULL,
                                                       cip_code = NULL,
                                                       moc_code = NULL,
                                                       rapids_code = NULL,
                                                       fein = NULL,
                                                       file_format = "csv") {

                      formatted_start <- private$.format_date(start_date)
                      formatted_end <- if (!is.null(end_date)) private$.format_date(end_date) else ""
                      if (formatted_end == "") {
                        formatted_end <- private$.get_next_30_days(formatted_start)
                      }

                      force_array <- function(x) {
                        if (is.null(x)) return(NULL)
                        return(as.list(x))
                      }

                      json_body <- list(
                        ordering = force_array(ordering),
                        state = force_array(state),
                        naics_code = force_array(naics_code),
                        zipcode = force_array(zipcode),
                        zipcode_radius = force_array(zipcode_radius),
                        employer = force_array(employer),
                        city = force_array(city),
                        job_title = force_array(job_title),
                        expired = expired,
                        onet_code = force_array(onet_code),
                        onet_code_25 = force_array(onet_code_25),
                        cip_code = force_array(cip_code),
                        moc_code = force_array(moc_code),
                        rapids_code = force_array(rapids_code),
                        fein = force_array(fein),
                        format = file_format
                      )
                      json_body <- private$.clean_params(json_body)

                      url <- paste0(self$base_url, "/api/async/jobs/", formatted_start, "/", formatted_end)

                      req <- request(url) %>%
                        req_headers(!!!self$headers) %>%
                        req_body_json(json_body)

                      resp <- private$.execute_req(req, success_code = 202)
                      return(resp_body_json(resp))
                    },

                    #' @description Polls an asynchronous task until complete and downloads it
                    download_report = function(uuid,
                                               filename = "report.csv",
                                               poll_interval = 5,
                                               return_df = FALSE) {

                      if (is.null(uuid) || length(uuid) == 0 || uuid == "") {
                        stop("The 'uuid' argument passed to download_report is empty or NULL.")
                      }

                      job_payload <- self$get_async_job_report(uuid)

                      get_status <- function(payload) {
                        if (!is.null(payload$status)) return(payload$status)
                        if (!is.null(payload$data$status)) return(payload$data$status)
                        return(NULL)
                      }

                      current_status <- get_status(job_payload)

                      while (!is.null(current_status) && length(current_status) > 0 &&
                             current_status %in% c("created", "queued", "in_progress")) {

                        message("Downloading... (Status: ", current_status, ")")
                        Sys.sleep(poll_interval)

                        job_payload <- self$get_async_job_report(uuid)
                        current_status <- get_status(job_payload)
                      }

                      if (is.null(current_status) || current_status != "done") {
                        stop("Async job finished with unexpected or missing status: ", ifelse(is.null(current_status), "NULL", current_status))
                      }

                      resource_node <- if (!is.null(job_payload$resource)) job_payload$resource else job_payload$data$resource
                      job_report_url <- resource_node$link

                      if (is.null(job_report_url)) {
                        stop("Could not find download resource link in API response payload.")
                      }

                      # CORRECTED PIPELINE: Use req_perform with a designated target output path
                      req <- request(job_report_url)
                      req_perform(req, path = filename, error_call = NULL)

                      if (return_df) {
                        df <- readr::read_csv(filename, show_col_types = FALSE)
                        return(df)
                      }
                      return(invisible(NULL))
                    }
                  ),

                  private = list(
                    .format_date = function(date_val) {
                      if (inherits(date_val, "POSIXt") || inherits(date_val, "Date")) {
                        return(format(date_val, "%Y-%m-%d"))
                      }
                      return(as.character(date_val))
                    },

                    .get_next_30_days = function(date_val) {
                      parsed_date <- as.Date(date_val, format = "%Y-%m-%d")
                      future_date <- parsed_date + 30
                      return(format(future_date, "%Y-%m-%d"))
                    },

                    .clean_params = function(param_list) {
                      Filter(function(x) {
                        !is.null(x) && length(x) > 0 && !private$.is_empty_list(x) && !identical(x, "")
                      }, param_list)
                    },

                    .is_empty_list = function(x) {
                      is.list(x) && length(x) == 0
                    },

                    .execute_req = function(req, success_code) {
                      resp <- req_perform(req, error_call = NULL)

                      if (resp_status(resp) != success_code) {
                        err_json <- tryCatch(resp_body_json(resp), error = function(e) list())
                        detail <- err_json$detail

                        if (is.list(detail)) {
                          msgs <- sapply(detail, function(item) {
                            if(is.list(item)) {
                              paste0(paste(item$loc, collapse = "."), ": ", item$msg)
                            } else {
                              as.character(item)
                            }
                          })
                          error_msg <- paste(msgs, collapse = " | ")
                        } else {
                          error_msg <- ifelse(is.null(detail), "Unknown error", as.character(detail))
                        }

                        stop(sprintf("API Validation Error (Status %s): %s", resp_status(resp), error_msg), call. = FALSE)
                      }
                      return(resp)
                    }
                  )
)
