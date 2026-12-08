module Enterprise::AsyncDispatcher
  def listeners
    super + [
      AutomationFlowListener.instance,
      CaptainListener.instance,
      Captain::ReportingEventListener.instance
    ]
  end
end
