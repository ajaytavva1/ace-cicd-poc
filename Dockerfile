# App image: compile the ACE project into a BAR, deploy it, and run the integration server
FROM ace-base:12

# Copy the Toolkit project into the image
COPY --chown=aceuser:mqbrkrs ace_cicd_poc /tmp/src/ace_cicd_poc

# Build the BAR and deploy it into the server work directory
RUN bash -c ". /opt/ibm/ace-12/server/bin/mqsiprofile \
 && ibmint package --input-path /tmp/src --output-bar-file /home/aceuser/ace_cicd_poc.bar --project ace_cicd_poc \
 && ibmint deploy --input-bar-file /home/aceuser/ace_cicd_poc.bar --output-work-directory /home/aceuser/ace-server"

# 7800 = HTTP flows, 7600 = admin web UI
EXPOSE 7600 7800
CMD ["bash", "-c", ". /opt/ibm/ace-12/server/bin/mqsiprofile && exec IntegrationServer --work-dir /home/aceuser/ace-server"]
