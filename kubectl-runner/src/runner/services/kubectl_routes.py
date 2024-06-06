from fastapi import APIRouter, FastAPI, Response, HTTPException
from fastapi.responses import JSONResponse
from .commands_service import CommandService
from ...tekstack_assistant.util.logger import AppLogger
from pydantic import BaseModel

class KubectlRoutes():
    def __init__(self, app: FastAPI):
        """
        Initializes a new SlackRoutes instance.

        Args:
            app (FastAPI): The main FastAPI app instance.
        """

        if not hasattr(app, "state") or not hasattr(app.state, "settings"):
            raise ValueError("The app settings are not set.")

        self.state = app.state

        self.router = APIRouter()
        self._configure_routes()
    
    def get_router(self) -> APIRouter:
        """
        Retrieves the router configured.

        Returns:
            APIRouter: The router configured with routes.
        """
        return self.router


    def _configure_routes(self):
        """Configures the kubectl routes and attaches them to the router."""

        class Command(BaseModel):
            command: str

        @self.router.post("/kubectl")
        async def execute_kubectl(command: Command) -> Response:
            """
            Endpoint for executing kubectl.

            Args:
                command (Command): Posted kubectl command

            Returns:
                Any: The result from execution of kubectl.
            """
            
            AppLogger.warning("Processing: %s", command.command)
            
            if await CommandService.is_valid_kubectl_command(command.command):
                AppLogger.warning("Valid kubectl command in response: %s", command.command)

                response_text: str = await CommandService.process_and_execute_command(command.command)
                return JSONResponse(content={"result": response_text})
            else:
                AppLogger.warning("Received invalid kubectl command. Skipping execution.")
                raise HTTPException(status_code=400, detail="Invalid kubectl command.")
            
        @self.router.post("/popeye")
        async def execute_popeye(command: Command) -> Response:
            """
            Endpoint for executing popeye.

            Args:
                command (Command): Posted popeye command

            Returns:
                Any: The result from execution of kubectl.
            """
            
            AppLogger.warning("Processing: %s", command.command)
            
            if await CommandService.is_valid_popeye_command(command.command):
                AppLogger.warning("Valid popeye command in response: %s", command.command)

                response_text: str = await CommandService.process_and_execute_command(command.command)
                return JSONResponse(content={"result": response_text})
            else:
                AppLogger.warning("Received invalid popeye command. Skipping execution.")
                raise HTTPException(status_code=400, detail="Invalid popeye command.")
            