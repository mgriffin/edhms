# Design document

## Architectural Choices

I decided to use Ruby as it's the language I'm most comfortable with.
While it may not offer the fastest performance, in this case most of the heavy lifting is done by calling Linux commands and parsing the outputs.

The stats are saved in two locations, as CSV delimited data.
Storing locally means that there is always a copy even if the connection to AWS is broken somehow.
Storing in AWS means that stats can be centrally aggregated without having to connect back to each individual machine.

CSV data can be easily manipulated, aggregated and viewed  with many programs which adds to ease of use.

## Trade Offs

Using CSV files to store data may not be the most performant, using a full on database would be better but would add move moving parts to the solution.

I chose to hard code a delay of 5 seconds into the script for each iteration, giving decent resolution without overwhelming either the machine or any logging endpoints.

I didn't add any automated tests to the project, instead relying on manually testing against a virtual machine and iterating from there.

## Scaling Issues

Each instance of the script will write to a file referencing the day and the hostname of the machine.
This could lead to a large number of files being written to AWS, but they would be small files so storage would not be an issue.

The difficulty would be in aggregating average information across the thousands of machines.
A scripted solution may work best rather than manually sifting through stats.

## Security Considerations

The AWS credentials are stored in a plain text file beside the script.
While this file can be locked down to only be readable by the script's user, this will still make them vulnerable.
I would recommend using a more secure method to store credentials like environment variables and a fleet wide password manager.

Data is stored in a private AWS bucket but would be available if the credentials were exposed.
The data is not particularly sensitive; there is no PII included in the output, for example.
