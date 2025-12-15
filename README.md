# gdoc-cli-links

A command-line interface (CLI) tool that provides a quick, fuzzy way to access URL resource links defined within a Google Docs document.

## Prerequisites

To use `gdoc-cli-links`, you need the following tools installed on your system:

*   **`jq`**: A lightweight and flexible command-line JSON processor.
*   **`fzf`**: A general-purpose command-line fuzzy finder. Ensure you have version `0.60.0` or higher, which supports the `--accept-nth` property.

## Usage

Follow these steps to set up and use `gdoc-cli-links`:

1.  **Create a Google Doc**: Structure your Google Doc with headings and normal text containing links. The script parses `HEADING_1`, `HEADING_3`, and `NORMAL_TEXT` to create a navigable hierarchy.

    **Example Google Doc Structure:**

    ```
    <h1>Project A<h1>
    <h2>Dev<h2>
    <h3>QA Env<h3>
    Logs: https://example.com/project-a/dev/qa/logs-explorer-link
    Dashboard: https://grafana.example.com/project-a/dev/qa/dashboard-link
    Service URL: https://service-qa.example.com/project-a
    <h3>Staging Env<h3>
    ... (similar links for staging)
    <h2>Production<h2>
    <h3>Prod US<h3>
    ... (similar links for Prod US)
    <h3>Prod EU<h3>
    .... (similar links for Prod EU)
    <h1>Project B<h1>
    ... (structure for Project B)
    ```

2.  **Enable Google Docs API**:
    *   Go to your [Google Cloud Console](https://console.cloud.google.com/).
    *   Create a new project or select an existing one.
    *   Navigate to "APIs & Services" > "Enabled APIs & services".
    *   Search for and enable the "Google Docs API".

3.  **Get the Script**: Copy `gdoc-links.sh` to a preferred location, or clone the repository.

    ```bash
    # Example: Clone the repository
    cd ~/Projects
    git clone git@github.com:ximik3/gdoc-cli-links.git
    ```

4.  **(Optional) Create an Alias**: For convenience, you can create a shell alias to easily invoke the script with your specific Google Doc ID and Google Cloud Project ID.

    ```bash
    alias gdl='~/Projects/gdoc-cli-links/gdoc-links.sh --doc-id="<YOUR_GOOGLE_DOC_ID>" --project-id="<YOUR_GOOGLE_CLOUD_PROJECT_ID>"'
    ```

    *   Replace `<YOUR_GOOGLE_DOC_ID>` with the actual ID of your Google Doc (found in the URL).
    *   Replace `<YOUR_GOOGLE_CLOUD_PROJECT_ID>` with your Google Cloud Project ID.

5.  **Access Links**: Now, simply calling `gdl` (or running the script directly with the required arguments) from your console will open a fuzzy selector:

    ```
    gdl
    ```

    You will see an interactive `fzf` prompt displaying entries like:

    ```
    Project A | Prod US | Logs
    Project A | Prod US | Dashboard
    Project A | Prod US | Service URL
    Project A | Prod EU | Logs
    Project A | Prod EU | Dashboard
    Project A | Prod EU | Service URL
    Project B | Prod US | Logs (...and so on, based on your document)
    >
    ```

    Type to filter the links. Selecting an entry and pressing `Enter` will automatically open the corresponding URL in your default web browser.