"""
Author: Patryk Golabek
Company: Translucent Computing Inc.
Copyright: 2023 Translucent Computing Inc.

Description: Utils for processing terminal commands.
"""
import re
import shlex
import subprocess
from typing import Union
import asyncio
from ...tekstack_assistant.util.logger import AppLogger
from ...tekstack_assistant.exception.custom_exceptions import CommandExecutionError


class CommandService:
    """Utility class for processing terminal commands."""

    KUBERNETES_COMMAND_REGEX = r"^kubectl\b"
    
    POPEYE_COMMAND_REGEX = r"^popeye\b"

    @staticmethod
    async def execute_command(command: Union[str, list[str]]) -> str:
        """Execute a command in a subprocess and return its output.

        Args:
            command (Union[str, List[str]]): A command to be executed. If a string is given,
                                            it is split by spaces.
                                            If a list is given, it is assumed to already be split.
                                            Example: ["kubectl", "get", "pv", "|", "wc", "-l"]
                                            Example: ["kubectl", "get", "namespaces"]

        Returns:
            str: The output of the executed command if successful.

        Raises:
            CommandExecutionError: If an error occurs during command execution.
        """
        AppLogger.info("Running command %s", command)
        
        if isinstance(command, str):
            command = command.split()
        
        try:
            if "|" in command:
                # Split the command into parts around the pipe, if it is present
                command_parts = [part.split() for part in " ".join(command).split("|")]
                process1 = await asyncio.create_subprocess_exec(
                    *command_parts[0], stdout=asyncio.subprocess.PIPE
                )
                stdout1, _ = await process1.communicate()
                if process1.returncode not in {0, 1}:  # Treat return code 1 as success for popeye
                    raise subprocess.CalledProcessError(process1.returncode, command_parts[0])

                process2 = await asyncio.create_subprocess_exec(
                    *command_parts[1], stdin=asyncio.subprocess.PIPE, stdout=asyncio.subprocess.PIPE
                )
                stdout2, _ = await process2.communicate(input=stdout1)
                if process2.returncode not in {0, 1}:  # Treat return code 1 as success for popeye
                    raise subprocess.CalledProcessError(process2.returncode, command_parts[1])

                output = stdout2.decode().strip()
                return output
            else:
                process = await asyncio.create_subprocess_exec(
                    *command, stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.PIPE
                )
                stdout, stderr = await process.communicate()
                
                AppLogger.warning("Process return code %s", process.returncode)
                
                if process.returncode not in {0, 1}:  # Treat return code 1 as success for popeye
                    stderr_output = stderr.decode().strip() if stderr else ""
                    raise subprocess.CalledProcessError(process.returncode, command, stderr_output)
                
                return stdout.decode().strip()
        except subprocess.CalledProcessError as exc:
            raise CommandExecutionError(
                description=f"Error: Command '{' '.join(command)}' "
                            f"returned non-zero exit status {exc.returncode}. "
                            f"Error: {exc.stderr if isinstance(exc.stderr, str) else ''}"
            ) from exc
        except Exception as exc:
            raise CommandExecutionError(
                description=f"Error: Unexpected error occurred while "
                            f"executing command '{' '.join(command)}'. {str(exc)}"
            ) from exc

            
    @staticmethod
    async def convert_command_to_list(command: str) -> list[str]:
        """Convert a command string to a command list.

        Args:
            command (str): String command with possible markdown delimiters (```), spaces and newlines.

        Returns:
            list[str]: A list where each item is a part of the command to be run.
        """

        # Clean the command string
        command_str = await CommandService.remove_markdown(command)

        return shlex.split(command_str)

    @staticmethod
    async def is_valid_kubectl_command(command: str) -> bool:
        """Check if a command is a valid kubectl command.

        Args:
            command (str): The response text to check.

        Returns:
            bool: True if the command is a valid kubectl command, False otherwise.
        """

        # Clean the command string, remove possible markdown delimiters (```), spaces and newlines.
        command = await CommandService.remove_markdown(command)

        # Check for Kubernetes command patterns
        if not re.match(CommandService.KUBERNETES_COMMAND_REGEX, command):
            return False

        # Convert the command content to a list
        command_list: list[str] = await CommandService.convert_command_to_list(command)

        # Check if the command starts with 'kubectl'
        return len(command_list) > 0 and command_list[0] == "kubectl"
    
    @staticmethod
    async def is_valid_popeye_command(command: str) -> bool:
        """Check if a command is a valid popeye command.

        Args:
            command (str): The response text to check.

        Returns:
            bool: True if the command is a valid popeye command, False otherwise.
        """

        # Clean the command string, remove possible markdown delimiters (```), spaces and newlines.
        command = await CommandService.remove_markdown(command)

        # Check for Kubernetes command patterns
        if not re.match(CommandService.POPEYE_COMMAND_REGEX, command):
            return False

        # Convert the command content to a list
        command_list: list[str] = await CommandService.convert_command_to_list(command)

        # Check if the command starts with 'popeye'
        return len(command_list) > 0 and command_list[0] == "popeye"

    @staticmethod
    async def remove_markdown(command_string: str) -> str:
        """Clean the command string.
        Remove leading/trailing markdown delimiters (```), spaces and newlines.

        Args:
            command_string (str): The command string to clean.

        Returns:
            str: Cleaned command string.
        """
        return command_string.strip("` \n").strip()

    @staticmethod
    async def process_and_execute_command(content: str) -> str:
        """Converts a markdown content string to a command list and then executes the command.

        Args:
            content (str): Markdown content containing the command.
                        The content should include a command to be run,
                        enclosed within markdown-style code block delimiters ("```").

        Returns:
            str: The output of the executed command if successful.

        Raises:
            CommandExecutionError: If an error occurs during command execution.
        """
        # Convert the command content to a list
        command = await CommandService.convert_command_to_list(content)

        # Execute the command and return the output
        return await CommandService.execute_command(command)